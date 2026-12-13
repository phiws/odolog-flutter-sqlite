import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/maintenance_models.dart';
import '../services/sync_service.dart';
import '../utils/reminder_helper.dart';
import 'add_service_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final SyncService _syncService = SyncService();
  final TextEditingController _searchCtrl = TextEditingController();

  List<Asset> _assets = [];
  List<ServiceRule> _rules = [];
  Asset? _selectedAsset;
  List<ServiceLog> _logs = [];
  bool _isLoading = true;
  int _selectedMenuIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final res = await _syncService.fetchAssetsAndRules();
    _assets = res['assets'] as List<Asset>;
    _rules = res['rules'] as List<ServiceRule>;

    if (_assets.isNotEmpty) {
      _selectedAsset = _assets.firstWhere(
        (a) => a.id == _selectedAsset?.id,
        orElse: () => _assets.first,
      );
      _logs = await _syncService.getServiceLogs(
        _selectedAsset!.id,
        keyword: _searchCtrl.text,
      );
    } else {
      _selectedAsset = null;
      _logs = [];
    }
    if (mounted) setState(() => _isLoading = false);
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF10375C),
      ),
    );
  }

  String _rp(int n) =>
      'Rp ${n.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}';
  String _km(int n) =>
      '${n.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')} KM';

  IconData _icon(String cat) {
    if (cat == 'mobil') return Icons.directions_car_rounded;
    if (cat == 'elektronik') return Icons.laptop_mac_rounded;
    if (cat == 'motor') return Icons.two_wheeler_rounded;
    return Icons.category_rounded;
  }

  Future<bool> _confirmDelete(String title, String message) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _showAssetForm([Asset? existing]) {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final plateCtrl = TextEditingController(text: existing?.plateOrSerial ?? '');
    final odoCtrl = TextEditingController(
      text: existing != null && existing.currentOdometer > 0
          ? existing.currentOdometer.toString()
          : '',
    );
    final customCatCtrl = TextEditingController(
      text: (existing != null && !['motor', 'mobil', 'elektronik'].contains(existing.category))
          ? existing.category
          : '',
    );

    String cat = (existing == null || ['motor', 'mobil', 'elektronik'].contains(existing.category))
        ? (existing?.category ?? 'motor')
        : 'custom';
    bool useOdo = existing != null
        ? existing.currentOdometer > 0 || ['motor', 'mobil'].contains(existing.category)
        : (cat == 'motor' || cat == 'mobil');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) {
          String nameHint = 'cth: Honda Vario 150';
          String serialLabel = 'Plat Nomor (Opsional)';
          String serialHint = 'cth: AB 1234 XY';

          if (cat == 'mobil') {
            nameHint = 'cth: Toyota Avanza';
          } else if (cat == 'elektronik') {
            nameHint = 'cth: PC Gaming / Laptop Kerja';
            serialLabel = 'Spesifikasi / Nomor Seri (Opsional)';
            serialHint = 'cth: Ryzen 5 / SN-98231';
          } else if (cat == 'custom') {
            nameHint = 'cth: Sepeda Lipat / AC Kamar';
            serialLabel = 'Keterangan / Nomor Seri (Opsional)';
            serialHint = 'cth: Lantai 2 / Warna Hitam';
          }

          return Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      existing == null ? 'Tambah Unit Baru' : 'Edit Profil Unit',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'motor', label: Text('Motor')),
                          ButtonSegment(value: 'mobil', label: Text('Mobil')),
                          ButtonSegment(value: 'elektronik', label: Text('PC')),
                          ButtonSegment(value: 'custom', label: Text('Custom')),
                        ],
                        selected: {cat},
                        onSelectionChanged: (s) => setModal(() {
                          cat = s.first;
                          useOdo = (cat == 'motor' || cat == 'mobil');
                        }),
                      ),
                    ),
                    if (cat == 'custom') ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: customCatCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Jenis Kategori Custom *',
                          hintText: 'cth: Sepeda, Genset, AC, Kamera',
                        ),
                        validator: (v) => (cat == 'custom' && (v == null || v.trim().isEmpty))
                            ? 'Jenis kategori wajib diisi'
                            : null,
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: nameCtrl,
                      decoration: InputDecoration(labelText: 'Nama Unit *', hintText: nameHint),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Nama unit tidak boleh kosong' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: plateCtrl,
                      decoration: InputDecoration(labelText: serialLabel, hintText: serialHint),
                    ),
                    if (cat == 'custom') ...[
                      const SizedBox(height: 6),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Unit ini memakai Odometer (KM)?', style: TextStyle(fontSize: 14)),
                        value: useOdo,
                        onChanged: (v) => setModal(() => useOdo = v),
                      ),
                    ],
                    if (useOdo) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: odoCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Odometer Saat Ini',
                          hintText: '0',
                          suffixText: 'KM',
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: const Color(0xFF10375C)),
                        onPressed: () async {
                          if (!formKey.currentState!.validate()) return;
                          final finalCat =
                              cat == 'custom' ? customCatCtrl.text.trim().toLowerCase() : cat;
                          final asset = Asset(
                            id: existing?.id ?? const Uuid().v4(),
                            name: nameCtrl.text.trim(),
                            category: finalCat,
                            plateOrSerial: plateCtrl.text.trim().isEmpty ? null : plateCtrl.text.trim(),
                            currentOdometer: useOdo ? (int.tryParse(odoCtrl.text) ?? 0) : 0,
                            isPinned: existing?.isPinned ?? false,
                            updatedAt: DateTime.now(),
                          );
                          Navigator.pop(ctx);
                          await _syncService.saveAsset(asset);
                          _selectedAsset = asset;
                          await _loadData();
                          _snack(existing == null ? 'Unit ditambahkan' : 'Unit diperbarui');
                        },
                        child: const Text('Simpan', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showUpdateKm() {
    if (_selectedAsset == null) return;
    final ctrl = TextEditingController(text: _selectedAsset!.currentOdometer.toString());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update Odometer'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Odometer Baru', suffixText: 'KM'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF10375C)),
            onPressed: () async {
              final km = int.tryParse(ctrl.text);
              if (km == null || km < 0) return;
              Navigator.pop(ctx);
              await _syncService.saveAsset(Asset(
                id: _selectedAsset!.id,
                name: _selectedAsset!.name,
                category: _selectedAsset!.category,
                plateOrSerial: _selectedAsset!.plateOrSerial,
                currentOdometer: km,
                isPinned: _selectedAsset!.isPinned,
                updatedAt: DateTime.now(),
              ));
              await _loadData();
              _snack('Odometer diperbarui ke ${_km(km)}');
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar({bool isDrawer = false}) {
    final menuItems = [
      (Icons.home_rounded, 'home'),
      (Icons.folder_rounded, 'riwayat'),
      (Icons.notifications_rounded, 'pengingat'),
      (Icons.location_on_rounded, 'bengkel'),
      (Icons.pie_chart_rounded, 'statistik'),
    ];
    final isPermanent = _syncService.isPermanentStorage;

    return Container(
      width: 245,
      height: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xFF10375C),
        boxShadow: [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 16,
            offset: Offset(4, 0),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 28),
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: const Color(0xFF0B253E),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(Icons.person_rounded, size: 54, color: Colors.white),
            ),
            const SizedBox(height: 16),
            const Text(
              'User ',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              isPermanent ? 'DB: Permanen (Documents)' : 'DB: Sementara (Sesi Ini)',
              style: TextStyle(
                color: isPermanent ? Colors.greenAccent.shade200 : Colors.amberAccent,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: menuItems.length,
                itemBuilder: (context, index) {
                  final (iconData, label) = menuItems[index];
                  final isSelected = _selectedMenuIndex == index;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Material(
                      color: isSelected ? Colors.white.withValues(alpha: 0.14) : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          setState(() => _selectedMenuIndex = index);
                          if (isDrawer) Navigator.pop(context);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                          child: Row(
                            children: [
                              Icon(
                                iconData,
                                color: isSelected ? Colors.white : const Color(0xFFCBD5E1),
                                size: 21,
                              ),
                              const SizedBox(width: 18),
                              Text(
                                label,
                                style: TextStyle(
                                  color: isSelected ? Colors.white : const Color(0xFFE2E8F0),
                                  fontSize: 15,
                                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            // KONTROL PENYIMPANAN PERMANEN / SEMENTARA & HAPUS SEMUA DATA
            Container(
              margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Simpan Permanen',
                        style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      Switch(
                        value: isPermanent,
                        activeThumbColor: Colors.greenAccent,
                        onChanged: (val) async {
                          await _syncService.setPermanentStorage(val);
                          _selectedAsset = null;
                          await _loadData();
                          _snack(val
                              ? 'Mode Permanen aktif (tersimpan di Documents)'
                              : 'Mode Sementara aktif (hilang saat ditutup)');
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.redAccent.shade100,
                        side: BorderSide(color: Colors.redAccent.withValues(alpha: 0.5)),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      onPressed: () async {
                        final ok = await _confirmDelete(
                          'Hapus Semua Data?',
                          'Seluruh unit dan riwayat servis (termasuk file database) akan dihapus bersih.',
                        );
                        if (!ok) return;
                        await _syncService.clearAllDatabase();
                        _selectedAsset = null;
                        await _loadData();
                        _snack('Semua data database berhasil dihapus');
                      },
                      icon: const Icon(Icons.delete_forever_rounded, size: 18),
                      label: const Text('Hapus Semua Data', style: TextStyle(fontSize: 12)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWideScreen = MediaQuery.of(context).size.width >= 760;

    return Scaffold(
      appBar: isWideScreen
          ? null
          : AppBar(
              backgroundColor: const Color(0xFF10375C),
              foregroundColor: Colors.white,
              title: const Text('OdoLog', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
      drawer: isWideScreen ? null : Drawer(child: _buildSidebar(isDrawer: true)),
      body: Row(
        children: [
          if (isWideScreen) _buildSidebar(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _buildActivePage(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF10375C),
        foregroundColor: Colors.white,
        onPressed: () async {
          if (_selectedAsset == null) {
            _showAssetForm();
            return;
          }
          final ok = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (_) => AddServiceScreen(
                asset: _selectedAsset!,
                rules: _rules.where((r) => r.category == _selectedAsset!.category).toList(),
                syncService: _syncService,
              ),
            ),
          );
          if (ok == true) _loadData();
        },
        icon: const Icon(Icons.add),
        label: Text(_selectedAsset == null ? 'Tambah Unit' : 'Catat Servis'),
      ),
    );
  }

  Widget _buildActivePage() {
    switch (_selectedMenuIndex) {
      case 1:
        return _buildAllHistoryView();
      case 2:
        return _buildRemindersView();
      case 3:
        return _buildWorkshopsView();
      case 4:
        return _buildStatsView();
      default:
        return _buildHomeDashboard();
    }
  }

  Widget _buildHomeDashboard() {
    final totalCost = _logs.fold<int>(0, (sum, e) => sum + e.cost);
    final showOdoOnHero = _selectedAsset != null &&
        (_selectedAsset!.category == 'motor' ||
            _selectedAsset!.category == 'mobil' ||
            _selectedAsset!.currentOdometer > 0);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 880),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 95),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Dashboard Perawatan',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                ),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF10375C)),
                  onPressed: () => _showAssetForm(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Unit Baru'),
                ),
              ],
            ),
            const SizedBox(height: 16),

            if (_assets.isNotEmpty) ...[
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _assets.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final a = _assets[i];
                    final active = a.id == _selectedAsset?.id;
                    return ChoiceChip(
                      avatar: Icon(
                        a.isPinned ? Icons.push_pin_rounded : _icon(a.category),
                        size: 16,
                      ),
                      label: Text(a.name),
                      selected: active,
                      onSelected: (_) async {
                        setState(() => _selectedAsset = a);
                        _logs = await _syncService.getServiceLogs(a.id, keyword: _searchCtrl.text);
                        setState(() {});
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
            ],

            if (_selectedAsset == null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const Text('Belum ada unit terdaftar', style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: const Color(0xFF10375C)),
                        onPressed: () => _showAssetForm(),
                        icon: const Icon(Icons.add),
                        label: const Text('Tambah Unit Pertama'),
                      ),
                    ],
                  ),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF10375C),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(_icon(_selectedAsset!.category), color: Colors.lightBlueAccent, size: 28),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _selectedAsset!.name,
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                              Text(
                                _selectedAsset!.plateOrSerial ?? _selectedAsset!.category.toUpperCase(),
                                style: const TextStyle(color: Colors.white70, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: _selectedAsset!.isPinned ? 'Lepas Pin Unit' : 'Pin Unit Utama',
                          icon: Icon(
                            _selectedAsset!.isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                            color: _selectedAsset!.isPinned ? Colors.amberAccent : Colors.white70,
                            size: 20,
                          ),
                          onPressed: () async {
                            final wasPinned = _selectedAsset!.isPinned;
                            await _syncService.togglePinAsset(_selectedAsset!);
                            await _loadData();
                            _snack(wasPinned ? 'Pin unit dilepas' : 'Unit disematkan ke urutan awal');
                          },
                        ),
                        IconButton(
                          tooltip: 'Edit Unit',
                          icon: const Icon(Icons.edit, color: Colors.lightBlueAccent, size: 20),
                          onPressed: () => _showAssetForm(_selectedAsset),
                        ),
                        IconButton(
                          tooltip: 'Hapus Unit',
                          icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                          onPressed: () async {
                            final ok = await _confirmDelete(
                              'Hapus Unit?',
                              'Unit "${_selectedAsset!.name}" beserta seluruh riwayat servisnya akan dihapus.',
                            );
                            if (!ok) return;
                            await _syncService.deleteAsset(_selectedAsset!.id);
                            _selectedAsset = null;
                            await _loadData();
                            _snack('Unit berhasil dihapus');
                          },
                        ),
                      ],
                    ),
                    if (showOdoOnHero) ...[
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _km(_selectedAsset!.currentOdometer),
                            style: const TextStyle(
                                color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800),
                          ),
                          FilledButton.tonal(
                            onPressed: _showUpdateKm,
                            child: const Text('Update KM'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(
                  child: Card(
                    child: ListTile(
                      title: const Text('Total Biaya', style: TextStyle(fontSize: 12)),
                      subtitle: Text(_rp(totalCost),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    ),
                  ),
                ),
                Expanded(
                  child: Card(
                    child: ListTile(
                      title: const Text('Total Servis', style: TextStyle(fontSize: 12)),
                      subtitle: Text('${_logs.length} Kali',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            if (_selectedAsset != null) ...[
              TextField(
                controller: _searchCtrl,
                onChanged: (val) async {
                  _logs = await _syncService.getServiceLogs(_selectedAsset!.id, keyword: val);
                  setState(() {});
                },
                decoration: InputDecoration(
                  hintText: 'Cari servis, bengkel, atau catatan...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () async {
                            _searchCtrl.clear();
                            _logs = await _syncService.getServiceLogs(_selectedAsset!.id);
                            setState(() {});
                          },
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 16),
            ],

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Riwayat Servis', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                if (_selectedAsset != null && _logs.isNotEmpty)
                  TextButton(
                    onPressed: () => setState(() => _selectedMenuIndex = 1),
                    child: const Text('Lihat Semua'),
                  ),
              ],
            ),
            if (_logs.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(child: Text('Belum ada catatan servis.')),
              )
            else
              ..._logs.map((log) {
                final status = ReminderHelper.evaluate(asset: _selectedAsset!, latestLog: log);
                final dateStr = log.serviceDate.toIso8601String().split('T').first;
                final subInfo = showOdoOnHero
                    ? '$dateStr • ${_km(log.odometerAtService)} • ${_rp(log.cost)}'
                    : '$dateStr • ${_rp(log.cost)}';

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: log.isPinned ? const Color(0xFF10375C) : Colors.grey.shade200,
                      width: log.isPinned ? 1.5 : 1,
                    ),
                  ),
                  child: ListTile(
                    leading: Icon(status.icon, color: status.color),
                    title: Text(log.serviceType, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(subInfo),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Pin',
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.all(6),
                          icon: Icon(
                            log.isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                            color: log.isPinned ? const Color(0xFF10375C) : Colors.grey,
                            size: 19,
                          ),
                          onPressed: () async {
                            await _syncService.togglePinServiceLog(log);
                            await _loadData();
                          },
                        ),
                        IconButton(
                          tooltip: 'Edit',
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.all(6),
                          icon: const Icon(Icons.edit_outlined, color: Colors.teal, size: 19),
                          onPressed: () async {
                            final ok = await Navigator.push<bool>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => AddServiceScreen(
                                  asset: _selectedAsset!,
                                  rules: _rules.where((r) => r.category == _selectedAsset!.category).toList(),
                                  syncService: _syncService,
                                  existingLog: log,
                                ),
                              ),
                            );
                            if (ok == true) _loadData();
                          },
                        ),
                        IconButton(
                          tooltip: 'Hapus',
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.all(6),
                          icon: const Icon(Icons.delete_outline, color: Colors.red, size: 19),
                          onPressed: () async {
                            final ok = await _confirmDelete(
                              'Hapus Catatan?',
                              'Catatan "${log.serviceType}" akan dihapus permanen.',
                            );
                            if (!ok) return;
                            await _syncService.deleteServiceLog(log.id);
                            await _loadData();
                            _snack('Catatan dihapus');
                          },
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildAllHistoryView() {
    if (_selectedAsset == null) {
      return const Center(child: Text('Pilih atau tambahkan unit terlebih dahulu.'));
    }
    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        Text('Semua Riwayat — ${_selectedAsset!.name}',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        if (_logs.isEmpty)
          const Text('Belum ada catatan.')
        else
          ..._logs.map((log) => Card(
                child: ListTile(
                  leading: Icon(
                    log.isPinned ? Icons.push_pin : Icons.build_rounded,
                    color: const Color(0xFF10375C),
                  ),
                  title: Text(log.serviceType, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                      '${log.serviceDate.toIso8601String().split('T').first} • ${log.workshopName ?? "Mandiri"}'),
                  trailing: Text(_rp(log.cost), style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              )),
      ],
    );
  }

  Widget _buildRemindersView() {
    if (_selectedAsset == null || _logs.isEmpty) {
      return const Center(child: Text('Belum ada jadwal pengingat servis.'));
    }
    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        Text('Status Pengingat — ${_selectedAsset!.name}',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        ..._logs.map((log) {
          final status = ReminderHelper.evaluate(asset: _selectedAsset!, latestLog: log);
          return Card(
            child: ListTile(
              leading: Icon(status.icon, color: status.color),
              title: Text(log.serviceType, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(status.subtitle),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildWorkshopsView() {
    final workshops = _logs
        .map((e) => e.workshopName)
        .where((w) => w != null && w.trim().isNotEmpty)
        .toSet()
        .toList();

    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        const Text('Riwayat Bengkel & Teknisi',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        if (workshops.isEmpty)
          const Text('Belum ada nama bengkel yang dicatat.')
        else
          ...workshops.map((w) => Card(
                child: ListTile(
                  leading: const Icon(Icons.location_on_rounded, color: Color(0xFF10375C)),
                  title: Text(w!, style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              )),
      ],
    );
  }

  Widget _buildStatsView() {
    final total = _logs.fold<int>(0, (s, e) => s + e.cost);
    if (_selectedAsset == null) {
      return const Center(child: Text('Pilih unit terlebih dahulu.'));
    }

    return FutureBuilder<List<StatRow>>(
      future: _syncService.getCostBreakdownByType(_selectedAsset!.id),
      builder: (context, snap) {
        final breakdown = snap.data ?? [];
        return ListView(
          padding: const EdgeInsets.all(22),
          children: [
            Text('Statistik Pengeluaran — ${_selectedAsset!.name}',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Card(
              color: const Color(0xFF10375C),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Total Akumulasi Biaya', style: TextStyle(color: Colors.white70)),
                    const SizedBox(height: 6),
                    Text(_rp(total),
                        style: const TextStyle(
                            color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text('Rincian Biaya per Jenis Servis',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (breakdown.isEmpty)
              const Text('Belum ada data pengeluaran.')
            else
              ...breakdown.map((row) {
                final type = row['service_type'] as String;
                final count = (row['total_count'] as num).toInt();
                final cost = (row['total_cost'] as num?)?.toInt() ?? 0;
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.pie_chart_rounded, color: Color(0xFF10375C)),
                    title: Text(type, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('$count kali perawatan'),
                    trailing: Text(_rp(cost),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  ),
                );
              }),
          ],
        );
      },
    );
  }
}