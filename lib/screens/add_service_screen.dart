import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/maintenance_models.dart';
import '../services/sync_service.dart';

class AddServiceScreen extends StatefulWidget {
  final Asset asset;
  final List<ServiceRule> rules;
  final SyncService syncService;
  final ServiceLog? existingLog;

  const AddServiceScreen({
    super.key,
    required this.asset,
    required this.rules,
    required this.syncService,
    this.existingLog,
  });

  @override
  State<AddServiceScreen> createState() => _AddServiceScreenState();
}

class _AddServiceScreenState extends State<AddServiceScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _odoController;
  late TextEditingController _nextKmController;
  final _customTypeController = TextEditingController();
  final _customIntervalDaysController = TextEditingController();
  late TextEditingController _costController;
  late TextEditingController _workshopController;
  late TextEditingController _notesController;

  ServiceRule? _selectedRule;
  bool _isCustomService = false;
  bool _saveAsTemplate = true;
  late DateTime _serviceDate;
  DateTime? _nextServiceDate;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final old = widget.existingLog;

    _odoController = TextEditingController(
      text: (old?.odometerAtService ?? widget.asset.currentOdometer).toString(),
    );
    _nextKmController = TextEditingController(
      text: old?.nextServiceKm?.toString() ?? '',
    );
    _costController = TextEditingController(text: (old?.cost ?? 0).toString());
    _workshopController = TextEditingController(text: old?.workshopName ?? '');
    _notesController = TextEditingController(text: old?.notes ?? '');
    _serviceDate = old?.serviceDate ?? DateTime.now();
    _nextServiceDate = old?.nextServiceDate;

    if (old != null) {
      final matched = widget.rules.where((r) => r.serviceType == old.serviceType);
      if (matched.isNotEmpty) {
        _selectedRule = matched.first;
      } else {
        _isCustomService = true;
        _customTypeController.text = old.serviceType;
      }
    } else if (widget.rules.isNotEmpty) {
      _selectedRule = widget.rules.first;
      _recalculateRecommendation();
    } else {
      _isCustomService = true;
    }
  }

  void _recalculateRecommendation() {
    if (_isCustomService) {
      final days = int.tryParse(_customIntervalDaysController.text);
      setState(() {
        _nextServiceDate = (days != null && days > 0)
            ? _serviceDate.add(Duration(days: days))
            : null;
      });
      return;
    }

    if (_selectedRule == null) return;
    final currentKm = int.tryParse(_odoController.text) ?? widget.asset.currentOdometer;

    setState(() {
      if (_selectedRule!.intervalKm != null) {
        _nextKmController.text = (currentKm + _selectedRule!.intervalKm!).toString();
      } else {
        _nextKmController.clear();
      }

      if (_selectedRule!.intervalDays != null) {
        _nextServiceDate = _serviceDate.add(Duration(days: _selectedRule!.intervalDays!));
      } else {
        _nextServiceDate = null;
      }
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _serviceDate,
      firstDate: DateTime(2015),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) {
      setState(() => _serviceDate = picked);
      _recalculateRecommendation();
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final String finalServiceType = _isCustomService
        ? _customTypeController.text.trim()
        : (_selectedRule?.serviceType ?? '');

    if (finalServiceType.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama jenis servis wajib diisi')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final odoAtService = int.tryParse(_odoController.text) ?? widget.asset.currentOdometer;
      final nextKm = int.tryParse(_nextKmController.text);

      if (_isCustomService && _saveAsTemplate && widget.existingLog == null) {
        final int? intervalKm = (nextKm != null && nextKm > odoAtService)
            ? (nextKm - odoAtService)
            : null;
        final int? intervalDays = int.tryParse(_customIntervalDaysController.text);

        await widget.syncService.saveCustomRule(
          category: widget.asset.category,
          serviceType: finalServiceType,
          intervalKm: intervalKm,
          intervalDays: intervalDays,
        );
      }

      final latestOdo = odoAtService > widget.asset.currentOdometer
          ? odoAtService
          : widget.asset.currentOdometer;

      final updatedAsset = Asset(
        id: widget.asset.id,
        name: widget.asset.name,
        category: widget.asset.category,
        plateOrSerial: widget.asset.plateOrSerial,
        currentOdometer: latestOdo,
        isPinned: widget.asset.isPinned,
        updatedAt: DateTime.now(),
      );

      final logData = ServiceLog(
        id: widget.existingLog?.id ?? const Uuid().v4(),
        assetId: widget.asset.id,
        serviceType: finalServiceType,
        serviceDate: _serviceDate,
        odometerAtService: odoAtService,
        nextServiceKm: nextKm,
        nextServiceDate: _nextServiceDate,
        cost: int.tryParse(_costController.text) ?? 0,
        workshopName: _workshopController.text.trim().isEmpty ? null : _workshopController.text.trim(),
        notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
        isPinned: widget.existingLog?.isPinned ?? false,
        updatedAt: DateTime.now(),
      );

      await widget.syncService.saveServiceLog(
        log: logData,
        updatedAsset: updatedAsset,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(widget.existingLog == null
              ? 'Catatan "$finalServiceType" berhasil ditambahkan!'
              : 'Catatan "$finalServiceType" berhasil diperbarui!'),
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateStr = _serviceDate.toIso8601String().split('T').first;
    final hasOdometer = widget.asset.category == 'motor' ||
        widget.asset.category == 'mobil' ||
        widget.asset.currentOdometer > 0;
    final isEdit = widget.existingLog != null;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF10375C),
        foregroundColor: Colors.white,
        title: Text(isEdit ? 'Edit Servis — ${widget.asset.name}' : 'Catat Servis — ${widget.asset.name}'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Jenis & Jadwal Perawatan',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                          ),
                          TextButton.icon(
                            onPressed: () {
                              setState(() {
                                _isCustomService = !_isCustomService;
                                if (!_isCustomService && widget.rules.isNotEmpty) {
                                  _selectedRule ??= widget.rules.first;
                                  _recalculateRecommendation();
                                } else {
                                  _nextKmController.clear();
                                }
                              });
                            },
                            icon: Icon(
                              _isCustomService ? Icons.list_rounded : Icons.edit_rounded,
                              size: 16,
                            ),
                            label: Text(_isCustomService ? 'Pilih dari Daftar' : 'Ketik Sendiri'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (!_isCustomService && widget.rules.isNotEmpty)
                        DropdownButtonFormField<ServiceRule?>(
                          initialValue: _selectedRule,
                          decoration: const InputDecoration(
                            labelText: 'Pilih Jenis Perawatan',
                            prefixIcon: Icon(Icons.build_circle_outlined),
                          ),
                          items: [
                            ...widget.rules.map((rule) {
                              return DropdownMenuItem<ServiceRule?>(
                                value: rule,
                                child: Text(rule.serviceType),
                              );
                            }),
                            const DropdownMenuItem<ServiceRule?>(
                              value: null,
                              child: Row(
                                children: [
                                  Icon(Icons.add_circle_outline_rounded, size: 18, color: Color(0xFF10375C)),
                                  SizedBox(width: 8),
                                  Text(
                                    'Ketik Jenis Servis Sendiri (Custom)...',
                                    style: TextStyle(color: Color(0xFF10375C), fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          onChanged: (val) {
                            if (val == null) {
                              setState(() {
                                _isCustomService = true;
                                _nextKmController.clear();
                              });
                            } else {
                              _selectedRule = val;
                              _recalculateRecommendation();
                            }
                          },
                        )
                      else ...[
                        TextFormField(
                          controller: _customTypeController,
                          decoration: const InputDecoration(
                            labelText: 'Nama Servis / Komponen (Ketik Sendiri)',
                            hintText: 'cth: Ganti Rantai, Cleaning Karbu, Ganti SSD',
                            prefixIcon: Icon(Icons.edit_note_rounded),
                          ),
                          validator: (v) =>
                              (_isCustomService && (v == null || v.trim().isEmpty))
                                  ? 'Nama jenis servis wajib diisi'
                                  : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _customIntervalDaysController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Pengingat Waktu Berikutnya (Opsional)',
                            hintText: 'cth: 90 (untuk 3 bulan lagi)',
                            suffixText: 'Hari lagi',
                            prefixIcon: Icon(Icons.timer_outlined),
                          ),
                          onChanged: (_) => _recalculateRecommendation(),
                        ),
                        if (!isEdit)
                          CheckboxListTile(
                            value: _saveAsTemplate,
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: const Text(
                              'Simpan nama servis ini ke daftar pilihan untuk nanti',
                              style: TextStyle(fontSize: 13),
                            ),
                            onChanged: (val) => setState(() => _saveAsTemplate = val ?? true),
                          ),
                      ],
                      const SizedBox(height: 14),
                      InkWell(
                        onTap: _pickDate,
                        borderRadius: BorderRadius.circular(14),
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Tanggal Servis',
                            prefixIcon: Icon(Icons.calendar_today_rounded),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(dateStr, style: const TextStyle(fontWeight: FontWeight.w600)),
                              const Text('Ubah', style: TextStyle(color: Color(0xFF10375C), fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ),
                      if (hasOdometer) ...[
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _odoController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'KM Saat Servis',
                                  suffixText: 'KM',
                                ),
                                onChanged: (_) => _recalculateRecommendation(),
                                validator: (v) => (v == null || v.isEmpty) ? 'Wajib diisi' : null,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _nextKmController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Target KM Berikutnya',
                                  hintText: 'Opsional',
                                  suffixText: 'KM',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Biaya & Rincian Bengkel / Tempat',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _costController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Total Biaya (Rp)',
                          prefixIcon: Icon(Icons.payments_outlined),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _workshopController,
                        decoration: const InputDecoration(
                          labelText: 'Nama Bengkel / Teknisi / Toko (Opsional)',
                          prefixIcon: Icon(Icons.storefront_outlined),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _notesController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Catatan Sparepart / Merek Oli / Detail (Opsional)',
                          alignLabelWithHint: true,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  height: 54,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF10375C),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: _isSaving ? null : _submit,
                    icon: const Icon(Icons.check_circle_rounded),
                    label: Text(
                      _isSaving
                          ? 'Menyimpan...'
                          : (isEdit ? 'Simpan Perubahan (Update)' : 'Simpan Catatan Servis'),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}