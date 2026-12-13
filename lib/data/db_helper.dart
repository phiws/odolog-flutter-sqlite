import 'dart:io' show Directory, File, Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class DbHelper {
  static final DbHelper _instance = DbHelper._internal();
  factory DbHelper() => _instance;
  DbHelper._internal();

  static Database? _db;
  static bool isPermanentMode = true; // true = Documents\OdoLogDB, false = Memori Sementara (In-Memory)

  bool get isSupported => !kIsWeb;

  Future<Database> get db async {
    if (_db != null && _db!.isOpen) return _db!;
    _db = await _open();
    return _db!;
  }

  /// Mendapatkan path file database permanen di folder Documents Windows
  Future<String> getPermanentDbPath() async {
    if (!kIsWeb && Platform.isWindows) {
      final userHome = Platform.environment['USERPROFILE'] ?? '.';
      final dir = Directory(join(userHome, 'Documents', 'OdoLogDB'));
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      return join(dir.path, 'odolog_local.db');
    }
    final dbPath = await getDatabasesPath();
    return join(dbPath, 'odolog_local.db');
  }

  Future<Database> _open() async {
    if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    // Jika mode sementara dipilih, gunakan inMemoryDatabasePath (hilang saat aplikasi ditutup)
    final String path = isPermanentMode
        ? await getPermanentDbPath()
        : inMemoryDatabasePath;

    return openDatabase(
      path,
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE assets (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            category TEXT NOT NULL,
            plate_or_serial TEXT,
            current_odometer INTEGER DEFAULT 0,
            pinned INTEGER DEFAULT 0,
            updated_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE service_logs (
            id TEXT PRIMARY KEY,
            asset_id TEXT NOT NULL,
            service_type TEXT NOT NULL,
            service_date TEXT NOT NULL,
            odometer_at_service INTEGER DEFAULT 0,
            next_service_km INTEGER,
            next_service_date TEXT,
            cost INTEGER DEFAULT 0,
            workshop_name TEXT,
            notes TEXT,
            pinned INTEGER DEFAULT 0,
            updated_at TEXT NOT NULL
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE assets ADD COLUMN pinned INTEGER DEFAULT 0');
          await db.execute('ALTER TABLE service_logs ADD COLUMN pinned INTEGER DEFAULT 0');
        }
      },
    );
  }

  /// Ganti mode penyimpanan (Permanen <-> Sementara)
  Future<void> switchStorageMode(bool permanent) async {
    if (isPermanentMode == permanent) return;
    if (_db != null && _db!.isOpen) {
      await _db!.close();
      _db = null;
    }
    isPermanentMode = permanent;
    await db;
  }

  /// Hapus seluruh isi tabel & file database permanen jika ada
  Future<void> resetAllData() async {
    if (_db != null && _db!.isOpen) {
      await _db!.delete('service_logs');
      await _db!.delete('assets');
      await _db!.close();
      _db = null;
    }

    if (!kIsWeb) {
      final permPath = await getPermanentDbPath();
      final file = File(permPath);
      if (await file.exists()) {
        await file.delete();
      }
    }
    await db; 
  }
}