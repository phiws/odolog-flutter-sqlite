import 'package:flutter/material.dart';
import '../models/maintenance_models.dart';
import '../services/sync_service.dart';

class HistoryScreen extends StatefulWidget {
  final Asset asset;
  final List<ServiceLog> logs;
  final SyncService syncService;

  const HistoryScreen({
    super.key,
    required this.asset,
    required this.logs,
    required this.syncService,
  });

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late List<ServiceLog> _logs;
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _logs = List.from(widget.logs);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  /// Tugas 3: Cari catatan memakai SQL LIKE
  Future<void> _onSearchChanged(String keyword) async {
    final results = await widget.syncService.getServiceLogs(
      widget.asset.id,
      keyword: keyword,
    );
    if (mounted) {
      setState(() => _logs = results);
    }
  }

  /// Tugas 1: Toggle Pin pada catatan servis
  Future<void> _togglePin(ServiceLog log) async {
    await widget.syncService.togglePinServiceLog(log);
    await _onSearchChanged(_searchCtrl.text);
  }

  Future<void> _deleteLog(ServiceLog log) async {
    await widget.syncService.deleteServiceLog(log.id);
    await _onSearchChanged(_searchCtrl.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Catatan ${log.serviceType} dihapus')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Riwayat — ${widget.asset.name}')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            children: [
              // Kolom Pencarian (SQL LIKE)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    hintText: 'Cari jenis servis, bengkel, atau catatan sparepart...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _searchCtrl.clear();
                              _onSearchChanged('');
                            },
                          )
                        : null,
                  ),
                ),
              ),
              Expanded(
                child: _logs.isEmpty
                    ? const Center(child: Text('Tidak ada catatan riwayat yang cocok.'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _logs.length,
                        itemBuilder: (context, index) {
                          final log = _logs[index];
                          final dateStr = log.serviceDate.toIso8601String().split('T').first;

                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: log.isPinned
                                    ? const Color(0xFF2563EB)
                                    : const Color(0xFFE2E8F0),
                                width: log.isPinned ? 1.5 : 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(9),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF2563EB).withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Icon(Icons.build_rounded, color: Color(0xFF2563EB), size: 18),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  log.serviceType,
                                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                                                ),
                                              ),
                                              if (log.isPinned) ...[
                                                const SizedBox(width: 6),
                                                const Icon(Icons.push_pin_rounded, size: 15, color: Color(0xFF2563EB)),
                                              ],
                                            ],
                                          ),
                                          Text(
                                            '$dateStr • ${log.odometerAtService} KM',
                                            style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: log.isPinned ? 'Lepas Pin' : 'Sematkan (Pin)',
                                      icon: Icon(
                                        log.isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                                        color: log.isPinned ? const Color(0xFF2563EB) : Colors.grey,
                                        size: 20,
                                      ),
                                      onPressed: () => _togglePin(log),
                                    ),
                                    IconButton(
                                      tooltip: 'Hapus Catatan',
                                      icon: const Icon(Icons.delete_outline_rounded, color: Colors.red, size: 20),
                                      onPressed: () => _deleteLog(log),
                                    ),
                                  ],
                                ),
                                if (log.nextServiceKm != null) ...[
                                  const SizedBox(height: 10),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEFF6FF),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      'Target Servis Berikutnya: ${log.nextServiceKm} KM',
                                      style: const TextStyle(
                                        color: Color(0xFF1D4ED8),
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                                const Divider(height: 22),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      log.workshopName ?? 'Servis Mandiri',
                                      style: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
                                    ),
                                    Text(
                                      'Rp ${log.cost}',
                                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                                    ),
                                  ],
                                ),
                                if (log.notes != null && log.notes!.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF8FAFC),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: const Color(0xFFE2E8F0)),
                                    ),
                                    child: Text(
                                      log.notes!,
                                      style: const TextStyle(fontSize: 13, color: Color(0xFF334155)),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}