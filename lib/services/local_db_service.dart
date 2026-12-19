import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class LocalDatabaseService {
  LocalDatabaseService._();
  static final LocalDatabaseService instance = LocalDatabaseService._();

  static const String _dbName = 'rekanpabrik_hybrid_cache.db';
  static const int _dbVersion = 1;
  static bool _ffiConfigured = false;

  Database? _db;

  static void ensurePlatformInitialized() {
    if (_ffiConfigured) return;
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    _ffiConfigured = true;
  }

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) {
      return _db!;
    }
    _db = await open();
    return _db!;
  }

  Future<Database> open({String? customPath}) async {
    ensurePlatformInitialized();
    if (_db != null && _db!.isOpen && customPath == null) {
      return _db!;
    }
    if (_db != null && _db!.isOpen && customPath != null) {
      await _db!.close();
      _db = null;
    }

    final String targetPath;
    if (customPath != null) {
      targetPath = customPath;
    } else {
      final dbDir = await getDatabasesPath();
      targetPath = p.join(dbDir, _dbName);
    }

    final opened = await openDatabase(
      targetPath,
      version: _dbVersion,
      onCreate: _onCreate,
    );
    _db = opened;
    return opened;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE cache_profile (
        cache_key TEXT PRIMARY KEY,
        role TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE cache_perusahaan (
        id_perusahaan INTEGER PRIMARY KEY,
        payload_json TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE cache_post_pekerjaan (
        id_post_pekerjaan INTEGER PRIMARY KEY,
        id_perusahaan INTEGER NOT NULL,
        status TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE cache_lamaran_pekerjaan (
        id_lamaran_pekerjaan INTEGER PRIMARY KEY,
        id_pelamar INTEGER NOT NULL,
        id_post_pekerjaan INTEGER NOT NULL,
        id_perusahaan INTEGER NOT NULL,
        status_lamaran TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE cache_saved_jobs (
        id_saved_jobs INTEGER PRIMARY KEY,
        id_pelamar INTEGER NOT NULL,
        id_post_pekerjaan INTEGER NOT NULL,
        payload_json TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE sync_meta (
        sync_key TEXT PRIMARY KEY,
        last_synced_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _recordSyncTime(
    DatabaseExecutor txn,
    String syncKey,
    String isoNow,
  ) async {
    await txn.insert(
      'sync_meta',
      {
        'sync_key': syncKey,
        'last_synced_at': isoNow,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<DateTime?> getLastSyncedAt(String syncKey) async {
    final db = await database;
    final rows = await db.query(
      'sync_meta',
      where: 'sync_key = ?',
      whereArgs: [syncKey],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final raw = rows.first['last_synced_at']?.toString();
    return raw != null ? DateTime.tryParse(raw) : null;
  }

  // ---------------------------------------------------------------------------
  // 1. CACHE PROFIL PENGGUNA AKTIF
  // ---------------------------------------------------------------------------
  Future<void> saveUserProfile(
    Map<String, dynamic> profileData, {
    String cacheKey = 'current_user',
  }) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();
    final role = (profileData['role'] ?? 'pelamar').toString();

    await db.transaction((txn) async {
      await txn.insert(
        'cache_profile',
        {
          'cache_key': cacheKey,
          'role': role,
          'payload_json': jsonEncode(profileData),
          'updated_at': now,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await _recordSyncTime(txn, 'profile_$cacheKey', now);
    });
  }

  Future<Map<String, dynamic>?> getCachedUserProfile({
    String cacheKey = 'current_user',
  }) async {
    final db = await database;
    final rows = await db.query(
      'cache_profile',
      where: 'cache_key = ?',
      whereArgs: [cacheKey],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final raw = rows.first['payload_json'] as String;
    return Map<String, dynamic>.from(jsonDecode(raw) as Map);
  }

  Future<void> clearCachedUserProfile({
    String cacheKey = 'current_user',
  }) async {
    final db = await database;
    await db.delete(
      'cache_profile',
      where: 'cache_key = ?',
      whereArgs: [cacheKey],
    );
  }

  // ---------------------------------------------------------------------------
  // 2. CACHE DAFTAR PERUSAHAAN / PABRIK
  // ---------------------------------------------------------------------------
  Future<void> savePerusahaanList(
    List<Map<String, dynamic>> companies,
  ) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      await txn.delete('cache_perusahaan');
      for (final item in companies) {
        final id = (item['id_perusahaan'] ?? item['id']) as int;
        await txn.insert(
          'cache_perusahaan',
          {
            'id_perusahaan': id,
            'payload_json': jsonEncode(item),
            'updated_at': now,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await _recordSyncTime(txn, 'perusahaan_all', now);
    });
  }

  Future<void> upsertPerusahaan(Map<String, dynamic> company) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();
    final id = (company['id_perusahaan'] ?? company['id']) as int;
    await db.insert(
      'cache_perusahaan',
      {
        'id_perusahaan': id,
        'payload_json': jsonEncode(company),
        'updated_at': now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getCachedPerusahaanList() async {
    final db = await database;
    final rows = await db.query(
      'cache_perusahaan',
      orderBy: 'id_perusahaan ASC',
    );
    return rows
        .map((r) =>
            Map<String, dynamic>.from(jsonDecode(r['payload_json'] as String) as Map))
        .toList();
  }

  Future<Map<String, dynamic>?> getCachedPerusahaanById(int idPerusahaan) async {
    final db = await database;
    final rows = await db.query(
      'cache_perusahaan',
      where: 'id_perusahaan = ?',
      whereArgs: [idPerusahaan],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Map<String, dynamic>.from(
      jsonDecode(rows.first['payload_json'] as String) as Map,
    );
  }

  // ---------------------------------------------------------------------------
  // 3. CACHE LOWONGAN PEKERJAAN
  // ---------------------------------------------------------------------------
  Future<void> saveAllPostPekerjaan(
    List<Map<String, dynamic>> jobs,
  ) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      await txn.delete('cache_post_pekerjaan');
      for (final job in jobs) {
        final idPost = job['id_post_pekerjaan'] as int;
        final idPerusahaan = (job['id_perusahaan'] ?? 1) as int;
        final status = (job['status'] ?? 'tersedia').toString();
        await txn.insert(
          'cache_post_pekerjaan',
          {
            'id_post_pekerjaan': idPost,
            'id_perusahaan': idPerusahaan,
            'status': status,
            'payload_json': jsonEncode(job),
            'updated_at': now,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await _recordSyncTime(txn, 'post_pekerjaan_all', now);
    });
  }

  Future<void> saveCompanyPostPekerjaan(
    int idPerusahaan,
    List<Map<String, dynamic>> jobs,
  ) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      await txn.delete(
        'cache_post_pekerjaan',
        where: 'id_perusahaan = ?',
        whereArgs: [idPerusahaan],
      );
      for (final job in jobs) {
        final idPost = job['id_post_pekerjaan'] as int;
        final status = (job['status'] ?? 'tersedia').toString();
        await txn.insert(
          'cache_post_pekerjaan',
          {
            'id_post_pekerjaan': idPost,
            'id_perusahaan': idPerusahaan,
            'status': status,
            'payload_json': jsonEncode(job),
            'updated_at': now,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await _recordSyncTime(txn, 'post_pekerjaan_company_$idPerusahaan', now);
    });
  }

  Future<void> upsertPostPekerjaan(Map<String, dynamic> job) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();
    final idPost = job['id_post_pekerjaan'] as int;
    final idPerusahaan = (job['id_perusahaan'] ?? 1) as int;
    final status = (job['status'] ?? 'tersedia').toString();

    await db.insert(
      'cache_post_pekerjaan',
      {
        'id_post_pekerjaan': idPost,
        'id_perusahaan': idPerusahaan,
        'status': status,
        'payload_json': jsonEncode(job),
        'updated_at': now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteCachedPostPekerjaan(int idPostPekerjaan) async {
    final db = await database;
    await db.delete(
      'cache_post_pekerjaan',
      where: 'id_post_pekerjaan = ?',
      whereArgs: [idPostPekerjaan],
    );
  }

  Future<List<Map<String, dynamic>>> getCachedAllPostPekerjaan() async {
    final db = await database;
    final rows = await db.query(
      'cache_post_pekerjaan',
      orderBy: 'id_post_pekerjaan DESC',
    );
    return rows
        .map((r) =>
            Map<String, dynamic>.from(jsonDecode(r['payload_json'] as String) as Map))
        .toList();
  }

  Future<List<Map<String, dynamic>>> getCachedPostPekerjaanByCompany(
    int idPerusahaan,
  ) async {
    final db = await database;
    final rows = await db.query(
      'cache_post_pekerjaan',
      where: 'id_perusahaan = ?',
      whereArgs: [idPerusahaan],
      orderBy: 'id_post_pekerjaan DESC',
    );
    return rows
        .map((r) =>
            Map<String, dynamic>.from(jsonDecode(r['payload_json'] as String) as Map))
        .toList();
  }

  Future<Map<String, dynamic>?> getCachedPostPekerjaanById(
    int idPostPekerjaan,
  ) async {
    final db = await database;
    final rows = await db.query(
      'cache_post_pekerjaan',
      where: 'id_post_pekerjaan = ?',
      whereArgs: [idPostPekerjaan],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Map<String, dynamic>.from(
      jsonDecode(rows.first['payload_json'] as String) as Map,
    );
  }

  // ---------------------------------------------------------------------------
  // 4. CACHE LAMARAN PEKERJAAN (RIWAYAT PELAMAR & DAFTAR PELAMAR HRD)
  // ---------------------------------------------------------------------------
  Future<void> saveLamaranForPelamar(
    int idPelamar,
    List<Map<String, dynamic>> applications,
  ) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      await txn.delete(
        'cache_lamaran_pekerjaan',
        where: 'id_pelamar = ?',
        whereArgs: [idPelamar],
      );
      for (final app in applications) {
        await _insertLamaranRow(txn, app, now);
      }
      await _recordSyncTime(txn, 'lamaran_pelamar_$idPelamar', now);
    });
  }

  Future<void> saveLamaranForCompany(
    int idPerusahaan,
    List<Map<String, dynamic>> applications,
  ) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      await txn.delete(
        'cache_lamaran_pekerjaan',
        where: 'id_perusahaan = ?',
        whereArgs: [idPerusahaan],
      );
      for (final app in applications) {
        await _insertLamaranRow(txn, app, now);
      }
      await _recordSyncTime(txn, 'lamaran_company_$idPerusahaan', now);
    });
  }

  Future<void> upsertLamaran(Map<String, dynamic> app) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();
    await _insertLamaranRow(db, app, now);
  }

  Future<void> _insertLamaranRow(
    DatabaseExecutor executor,
    Map<String, dynamic> app,
    String isoNow,
  ) async {
    final idLamaran = app['id_lamaran_pekerjaan'] as int;
    final idPelamar = (app['id_pelamar'] ?? 0) as int;
    final idPost = (app['id_post_pekerjaan'] ?? 0) as int;
    final idPerusahaan = (app['id_perusahaan'] ?? 0) as int;
    final status =
        (app['status_lamaran'] ?? app['status'] ?? 'diproses').toString();

    await executor.insert(
      'cache_lamaran_pekerjaan',
      {
        'id_lamaran_pekerjaan': idLamaran,
        'id_pelamar': idPelamar,
        'id_post_pekerjaan': idPost,
        'id_perusahaan': idPerusahaan,
        'status_lamaran': status,
        'payload_json': jsonEncode(app),
        'updated_at': isoNow,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getCachedLamaranByPelamar(
    int idPelamar,
  ) async {
    final db = await database;
    final rows = await db.query(
      'cache_lamaran_pekerjaan',
      where: 'id_pelamar = ?',
      whereArgs: [idPelamar],
      orderBy: 'id_lamaran_pekerjaan DESC',
    );
    return rows
        .map((r) =>
            Map<String, dynamic>.from(jsonDecode(r['payload_json'] as String) as Map))
        .toList();
  }

  Future<List<Map<String, dynamic>>> getCachedLamaranByCompany(
    int idPerusahaan,
  ) async {
    final db = await database;
    final rows = await db.query(
      'cache_lamaran_pekerjaan',
      where: 'id_perusahaan = ?',
      whereArgs: [idPerusahaan],
      orderBy: 'id_lamaran_pekerjaan DESC',
    );
    return rows
        .map((r) =>
            Map<String, dynamic>.from(jsonDecode(r['payload_json'] as String) as Map))
        .toList();
  }

  Future<List<Map<String, dynamic>>> getCachedLamaranByJob(
    int idPostPekerjaan,
  ) async {
    final db = await database;
    final rows = await db.query(
      'cache_lamaran_pekerjaan',
      where: 'id_post_pekerjaan = ?',
      whereArgs: [idPostPekerjaan],
      orderBy: 'id_lamaran_pekerjaan DESC',
    );
    return rows
        .map((r) =>
            Map<String, dynamic>.from(jsonDecode(r['payload_json'] as String) as Map))
        .toList();
  }

  Future<Map<String, dynamic>?> getCachedLamaranById(
    int idLamaranPekerjaan,
  ) async {
    final db = await database;
    final rows = await db.query(
      'cache_lamaran_pekerjaan',
      where: 'id_lamaran_pekerjaan = ?',
      whereArgs: [idLamaranPekerjaan],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Map<String, dynamic>.from(
      jsonDecode(rows.first['payload_json'] as String) as Map,
    );
  }

  // ---------------------------------------------------------------------------
  // 5. CACHE LOWONGAN TERSIMPAN (SAVED JOBS)
  // ---------------------------------------------------------------------------
  Future<void> saveSavedJobsForPelamar(
    int idPelamar,
    List<Map<String, dynamic>> savedJobs,
  ) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      await txn.delete(
        'cache_saved_jobs',
        where: 'id_pelamar = ?',
        whereArgs: [idPelamar],
      );
      for (final item in savedJobs) {
        final idSaved = item['id_saved_jobs'] as int;
        final idPost = (item['id_post_pekerjaan'] ?? 0) as int;
        await txn.insert(
          'cache_saved_jobs',
          {
            'id_saved_jobs': idSaved,
            'id_pelamar': idPelamar,
            'id_post_pekerjaan': idPost,
            'payload_json': jsonEncode(item),
            'updated_at': now,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await _recordSyncTime(txn, 'saved_jobs_pelamar_$idPelamar', now);
    });
  }

  Future<List<Map<String, dynamic>>> getCachedSavedJobsByPelamar(
    int idPelamar,
  ) async {
    final db = await database;
    final rows = await db.query(
      'cache_saved_jobs',
      where: 'id_pelamar = ?',
      whereArgs: [idPelamar],
      orderBy: 'id_saved_jobs DESC',
    );
    return rows
        .map((r) =>
            Map<String, dynamic>.from(jsonDecode(r['payload_json'] as String) as Map))
        .toList();
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
    }
    _db = null;
  }
}
