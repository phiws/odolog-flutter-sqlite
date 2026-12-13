import 'package:sqflite/sqflite.dart';
import '../data/db_helper.dart';
import '../models/maintenance_models.dart';

typedef StatRow = Map<String, Object?>;

class SyncService {
  final DbHelper _dbHelper = DbHelper();

  static final List<Asset> _webMemoryAssets = [];
  static final List<ServiceLog> _webMemoryLogs = [];

  static final List<ServiceRule> _defaultRules = [
    ServiceRule(id: 1, category: 'motor', serviceType: 'Ganti Oli Mesin', intervalKm: 2000, intervalDays: 60),
    ServiceRule(id: 2, category: 'motor', serviceType: 'Ganti Oli Gardan', intervalKm: 4000, intervalDays: 120),
    ServiceRule(id: 3, category: 'motor', serviceType: 'Servis CVT / Tune-Up', intervalKm: 6000, intervalDays: 180),
    ServiceRule(id: 4, category: 'motor', serviceType: 'Ganti Kampas Rem', intervalKm: 10000, intervalDays: 365),
    ServiceRule(id: 5, category: 'motor', serviceType: 'Ganti Ban', intervalKm: 15000, intervalDays: 540),
    ServiceRule(id: 6, category: 'mobil', serviceType: 'Ganti Oli Mesin', intervalKm: 5000, intervalDays: 90),
    ServiceRule(id: 7, category: 'mobil', serviceType: 'Spooring & Balancing', intervalKm: 10000, intervalDays: 180),
    ServiceRule(id: 8, category: 'elektronik', serviceType: 'Repasta Thermal & Cleaning', intervalKm: null, intervalDays: 180),
  ];

  bool get isPermanentStorage => DbHelper.isPermanentMode;

  Future<void> setPermanentStorage(bool permanent) async {
    await _dbHelper.switchStorageMode(permanent);
  }

  Future<void> clearAllDatabase() async {
    _webMemoryAssets.clear();
    _webMemoryLogs.clear();
    if (_dbHelper.isSupported) {
      await _dbHelper.resetAllData();
    }
  }

  Future<bool> saveAsset(Asset asset) async {
    if (_dbHelper.isSupported) {
      final db = await _dbHelper.db;
      await db.insert(
        'assets',
        asset.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return true;
    } else {
      final idx = _webMemoryAssets.indexWhere((a) => a.id == asset.id);
      if (idx >= 0) {
        _webMemoryAssets[idx] = asset;
      } else {
        _webMemoryAssets.insert(0, asset);
      }
      return true;
    }
  }

  Future<void> togglePinAsset(Asset asset) async {
    final newPin = !asset.isPinned;
    if (_dbHelper.isSupported) {
      final db = await _dbHelper.db;
      await db.update(
        'assets',
        {'pinned': newPin ? 1 : 0},
        where: 'id = ?',
        whereArgs: [asset.id],
      );
    } else {
      final idx = _webMemoryAssets.indexWhere((a) => a.id == asset.id);
      if (idx >= 0) {
        _webMemoryAssets[idx] = Asset(
          id: asset.id,
          name: asset.name,
          category: asset.category,
          plateOrSerial: asset.plateOrSerial,
          currentOdometer: asset.currentOdometer,
          isPinned: newPin,
          updatedAt: DateTime.now(),
        );
      }
    }
  }

  Future<void> deleteAsset(String assetId) async {
    if (_dbHelper.isSupported) {
      final db = await _dbHelper.db;
      await db.delete('service_logs', where: 'asset_id = ?', whereArgs: [assetId]);
      await db.delete('assets', where: 'id = ?', whereArgs: [assetId]);
    } else {
      _webMemoryAssets.removeWhere((a) => a.id == assetId);
      _webMemoryLogs.removeWhere((l) => l.assetId == assetId);
    }
  }

  Future<bool> saveServiceLog({
    required ServiceLog log,
    required Asset updatedAsset,
  }) async {
    await saveAsset(updatedAsset);

    if (_dbHelper.isSupported) {
      final db = await _dbHelper.db;
      await db.insert(
        'service_logs',
        log.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return true;
    } else {
      final idx = _webMemoryLogs.indexWhere((l) => l.id == log.id);
      if (idx >= 0) {
        _webMemoryLogs[idx] = log;
      } else {
        _webMemoryLogs.insert(0, log);
      }
      return true;
    }
  }

  Future<void> togglePinServiceLog(ServiceLog log) async {
    final newPinState = !log.isPinned;
    if (_dbHelper.isSupported) {
      final db = await _dbHelper.db;
      await db.update(
        'service_logs',
        {'pinned': newPinState ? 1 : 0},
        where: 'id = ?',
        whereArgs: [log.id],
      );
    } else {
      final idx = _webMemoryLogs.indexWhere((l) => l.id == log.id);
      if (idx >= 0) {
        _webMemoryLogs[idx] = ServiceLog(
          id: log.id,
          assetId: log.assetId,
          serviceType: log.serviceType,
          serviceDate: log.serviceDate,
          odometerAtService: log.odometerAtService,
          nextServiceKm: log.nextServiceKm,
          nextServiceDate: log.nextServiceDate,
          cost: log.cost,
          workshopName: log.workshopName,
          notes: log.notes,
          isPinned: newPinState,
          updatedAt: log.updatedAt,
        );
      }
    }
  }

  Future<void> deleteServiceLog(String logId) async {
    if (_dbHelper.isSupported) {
      final db = await _dbHelper.db;
      await db.delete('service_logs', where: 'id = ?', whereArgs: [logId]);
    } else {
      _webMemoryLogs.removeWhere((l) => l.id == logId);
    }
  }

  Future<List<ServiceLog>> getServiceLogs(String assetId, {String keyword = ''}) async {
    final q = keyword.trim();

    if (_dbHelper.isSupported) {
      final db = await _dbHelper.db;

      if (q.isEmpty) {
        final rows = await db.query(
          'service_logs',
          where: 'asset_id = ?',
          whereArgs: [assetId],
          orderBy: 'pinned DESC, service_date DESC',
        );
        return rows.map(ServiceLog.fromMap).toList();
      } else {
        final rows = await db.query(
          'service_logs',
          where: 'asset_id = ? AND (service_type LIKE ? OR notes LIKE ? OR workshop_name LIKE ?)',
          whereArgs: [assetId, '%$q%', '%$q%', '%$q%'],
          orderBy: 'pinned DESC, service_date DESC',
        );
        return rows.map(ServiceLog.fromMap).toList();
      }
    }

    var list = _webMemoryLogs.where((l) => l.assetId == assetId).toList();
    if (q.isNotEmpty) {
      final lower = q.toLowerCase();
      list = list
          .where((l) =>
              l.serviceType.toLowerCase().contains(lower) ||
              (l.notes?.toLowerCase().contains(lower) ?? false) ||
              (l.workshopName?.toLowerCase().contains(lower) ?? false))
          .toList();
    }
    list.sort((a, b) => (b.isPinned ? 1 : 0).compareTo(a.isPinned ? 1 : 0));
    return list;
  }

  Future<List<StatRow>> getCostBreakdownByType(String assetId) async {
    if (_dbHelper.isSupported) {
      final db = await _dbHelper.db;
      return await db.rawQuery(
        'SELECT service_type, COUNT(*) as total_count, SUM(cost) as total_cost '
        'FROM service_logs WHERE asset_id = ? GROUP BY service_type ORDER BY total_cost DESC',
        [assetId],
      );
    }

    final Map<String, StatRow> grouped = {};
    for (final l in _webMemoryLogs.where((e) => e.assetId == assetId)) {
      final existing = grouped[l.serviceType];
      if (existing == null) {
        grouped[l.serviceType] = {
          'service_type': l.serviceType,
          'total_count': 1,
          'total_cost': l.cost,
        };
      } else {
        grouped[l.serviceType] = {
          'service_type': l.serviceType,
          'total_count': (existing['total_count'] as int) + 1,
          'total_cost': (existing['total_cost'] as int) + l.cost,
        };
      }
    }
    return grouped.values.toList();
  }

  Future<void> saveCustomRule({
    required String category,
    required String serviceType,
    int? intervalKm,
    int? intervalDays,
  }) async {
    final exists = _defaultRules.any(
      (r) =>
          r.category.toLowerCase() == category.toLowerCase() &&
          r.serviceType.toLowerCase() == serviceType.toLowerCase(),
    );
    if (!exists) {
      _defaultRules.add(
        ServiceRule(
          id: _defaultRules.length + 1,
          category: category,
          serviceType: serviceType,
          intervalKm: intervalKm,
          intervalDays: intervalDays,
        ),
      );
    }
  }

  Future<dynamic> fetchAssetsAndRules({String searchAsset = ''}) async {
    List<Asset> assets = [];

    if (_dbHelper.isSupported) {
      final db = await _dbHelper.db;
      final q = searchAsset.trim();
      final rows = q.isEmpty
          ? await db.query('assets', orderBy: 'pinned DESC, updated_at DESC')
          : await db.query(
              'assets',
              where: 'name LIKE ? OR plate_or_serial LIKE ?',
              whereArgs: ['%$q%', '%$q%'],
              orderBy: 'pinned DESC, updated_at DESC',
            );
      assets = rows.map(Asset.fromMap).toList();
    } else {
      assets = List.from(_webMemoryAssets);
      assets.sort((a, b) => (b.isPinned ? 1 : 0).compareTo(a.isPinned ? 1 : 0));
    }

    return {
      'assets': assets,
      'rules': List<ServiceRule>.from(_defaultRules),
    };
  }
}