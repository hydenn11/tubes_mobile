import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:rekanpabrik/dummy/dummy_account.dart';
import 'package:rekanpabrik/dummy/dummy_perusahaan.dart';
import 'package:rekanpabrik/dummy/dummy_postingan_pekerjaan.dart';
import 'package:rekanpabrik/services/local_db_service.dart';
import 'package:rekanpabrik/services/network_service.dart';
import 'package:rekanpabrik/services/supabase_service.dart';

class PerusahaanAPI {
  final String apiUrl = 'hybrid_supabase';

  Map<String, dynamic> _mapSupabaseCompanyRow(Map<String, dynamic> row) {
    final int id = (row['id_perusahaan'] as num).toInt();
    final String namaPerusahaan =
        (row['nama_perusahaan'] ?? row['nama'] ?? 'Perusahaan')
            .toString()
            .trim();
    final String nama = (row['nama'] ?? namaPerusahaan).toString().trim();
    final String about = (row['about'] ??
            'Perusahaan industri manufaktur mitra RekanPabrik.')
        .toString();
    final String alamat =
        (row['alamat'] ?? 'Kawasan Industri, Indonesia').toString();
    final String pict =
        (row['profile_pict'] ?? 'assets/img/logoRekanPabrik.png').toString();
    final String email =
        (row['email_kontak'] ?? 'hrd@rekanpabrik.com').toString();

    int activeJobsCount = 0;
    if (row['post_pekerjaan'] is List) {
      final posts = row['post_pekerjaan'] as List;
      activeJobsCount = posts.where((j) {
        if (j is Map) {
          final st = (j['status'] ?? 'tersedia').toString().toLowerCase();
          return st != 'ditutup';
        }
        return false;
      }).length;
    }

    return {
      'id_perusahaan': id,
      'id': id,
      'nama_perusahaan': namaPerusahaan,
      'nama': nama,
      'namaPerusahaanAsli': namaPerusahaan,
      'email': email,
      'about_me': about,
      'about': about,
      'profile_pict': pict,
      'img': pict,
      'alamat': alamat,
      'jumlah_posting': activeJobsCount,
      'jumlahLowongan': activeJobsCount,
    };
  }

  List<Map<String, dynamic>> _formatPerusahaanList() {
    return dummyPerusahaan.map((item) {
      final id = item['id'] ?? 1;
      final nama = item['namaPerusahaanAsli'] ?? item['nama'] ?? 'Perusahaan';
      final emailName = (item['nama'] ?? 'perusahaan')
          .toString()
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]'), '');

      final activeJobsCount = dummyPostPekerjaan
          .where((j) =>
              j['id_perusahaan'] == id &&
              j['status']?.toString().toLowerCase() != 'ditutup')
          .length;
      final jumlahLowongan = activeJobsCount > 0
          ? activeJobsCount
          : (item['jumlahLowongan'] ?? 0);

      return {
        'id_perusahaan': id,
        'id': id,
        'nama_perusahaan': nama,
        'nama': item['nama'] ?? nama,
        'namaPerusahaanAsli': nama,
        'email': '$emailName@rekanpabrik.com',
        'about_me': item['about'] ?? 'Perusahaan terkemuka di Indonesia.',
        'about': item['about'] ?? 'Perusahaan terkemuka di Indonesia.',
        'profile_pict': item['img'] ?? 'assets/img/logoRekanPabrik.png',
        'img': item['img'] ?? 'assets/img/logoRekanPabrik.png',
        'alamat': item['alamat'] ?? 'Indonesia',
        'jumlah_posting': jumlahLowongan,
        'jumlahLowongan': jumlahLowongan,
      };
    }).toList();
  }

  int _findCompanyAccountIndex(int? idperusahaan, String? currentEmail) {
    if (currentEmail != null && currentEmail.isNotEmpty) {
      final idxByEmail = dummyAccounts.indexWhere(
        (acc) =>
            acc['email']?.toString().toLowerCase() ==
            currentEmail.toLowerCase(),
      );
      if (idxByEmail != -1) return idxByEmail;
    }
    if (idperusahaan != null) {
      return dummyAccounts.indexWhere(
        (acc) => acc['id_perusahaan'] == idperusahaan,
      );
    }
    return -1;
  }

  String _guessImageMime(String ext) {
    switch (ext.toLowerCase()) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'gif':
        return 'image/gif';
      default:
        return 'image/jpeg';
    }
  }

  Future<void> _syncLocalProfileAndCompanyCache(
    int idPerusahaan,
    Map<String, dynamic> patch,
  ) async {
    try {
      final cachedProfile =
          await LocalDatabaseService.instance.getCachedUserProfile();
      if (cachedProfile != null &&
          cachedProfile['id_perusahaan'] == idPerusahaan) {
        await LocalDatabaseService.instance.saveUserProfile({
          ...cachedProfile,
          ...patch,
        });
      }

      final cachedCompany = await LocalDatabaseService.instance
          .getCachedPerusahaanById(idPerusahaan);
      if (cachedCompany != null) {
        await LocalDatabaseService.instance.upsertPerusahaan({
          ...cachedCompany,
          ...patch,
        });
      }
    } catch (_) {}
  }

  Future<bool> updateProfilePicture({
    required int idperusahaan,
    required File imagePath,
  }) async {
    String finalPicturePath = imagePath.path;

    if (SupabaseService.instance.isInitialized) {
      if (!await NetworkService.instance.isOnline()) {
        return false;
      }
      try {
        final client = SupabaseService.instance.client;
        final rawName = imagePath.path.split(RegExp(r'[\\/]')).last;
        final ext = rawName.contains('.') ? rawName.split('.').last : 'png';
        final storagePath =
            'perusahaan_${idperusahaan}_${DateTime.now().millisecondsSinceEpoch}.$ext';
        final bytes = await imagePath.readAsBytes();

        await client.storage.from('avatars').uploadBinary(
              storagePath,
              bytes,
              fileOptions: FileOptions(
                upsert: true,
                contentType: _guessImageMime(ext),
              ),
            );

        final publicUrl =
            client.storage.from('avatars').getPublicUrl(storagePath);
        await client
            .from('perusahaan')
            .update({'profile_pict': publicUrl})
            .eq('id_perusahaan', idperusahaan);

        finalPicturePath = publicUrl;
      } catch (_) {
        return false;
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final currentEmail = prefs.getString('user_email');
    await prefs.setString('user_profile_pict', finalPicturePath);

    final accIndex = _findCompanyAccountIndex(idperusahaan, currentEmail);
    if (accIndex != -1) {
      dummyAccounts[accIndex]['profile_pict'] = finalPicturePath;
    }
    final compIndex =
        dummyPerusahaan.indexWhere((c) => c['id'] == idperusahaan);
    if (compIndex != -1) {
      dummyPerusahaan[compIndex]['img'] = finalPicturePath;
    }

    await _syncLocalProfileAndCompanyCache(idperusahaan, {
      'profile_pict': finalPicturePath,
      'img': finalPicturePath,
    });

    return true;
  }

  Future<bool> updateProfileData({
    required int idperusahaan,
    required String email,
    required String namaPerusahaan,
    required String tentangPerusahaan,
    required String alamatPerusahaan,
  }) async {
    final cleanName = namaPerusahaan.trim();
    final cleanEmail = email.trim();
    final cleanAbout = tentangPerusahaan.trim();
    final cleanAlamat = alamatPerusahaan.trim();

    final prefs = await SharedPreferences.getInstance();
    final oldEmail = prefs.getString('user_email');
    final idAkunHrd = prefs.getInt('user_id_akun_hrd');

    if (SupabaseService.instance.isInitialized) {
      if (!await NetworkService.instance.isOnline()) {
        return false;
      }
      try {
        final client = SupabaseService.instance.client;
        await client
            .from('perusahaan')
            .update({
              'nama': cleanName,
              'nama_perusahaan': cleanName,
              'email_kontak': cleanEmail,
              'about': cleanAbout,
              'alamat': cleanAlamat,
            })
            .eq('id_perusahaan', idperusahaan);

        if (idAkunHrd != null) {
          await client
              .from('akun_hrd')
              .update({'email': cleanEmail})
              .eq('id_akun_hrd', idAkunHrd);
        } else if (oldEmail != null && oldEmail.isNotEmpty) {
          await client
              .from('akun_hrd')
              .update({'email': cleanEmail})
              .ilike('email', oldEmail);
        }
      } catch (_) {
        return false;
      }
    }

    await prefs.setString('user_name', cleanName);
    await prefs.setString('user_nama_perusahaan', cleanName);
    await prefs.setString('user_email', cleanEmail);
    await prefs.setString('user_alamat', cleanAlamat);
    await prefs.setString('user_about', cleanAbout);

    final accIndex = _findCompanyAccountIndex(idperusahaan, oldEmail);
    if (accIndex != -1) {
      dummyAccounts[accIndex]['name'] = cleanName;
      dummyAccounts[accIndex]['nama_perusahaan'] = cleanName;
      dummyAccounts[accIndex]['email'] = cleanEmail;
      dummyAccounts[accIndex]['alamat'] = cleanAlamat;
      dummyAccounts[accIndex]['about'] = cleanAbout;
    }

    final compIndex =
        dummyPerusahaan.indexWhere((c) => c['id'] == idperusahaan);
    if (compIndex != -1) {
      dummyPerusahaan[compIndex]['nama'] = cleanName;
      dummyPerusahaan[compIndex]['namaPerusahaanAsli'] = cleanName;
      dummyPerusahaan[compIndex]['alamat'] = cleanAlamat;
      dummyPerusahaan[compIndex]['about'] = cleanAbout;
    }

    await _syncLocalProfileAndCompanyCache(idperusahaan, {
      'nama': cleanName,
      'nama_perusahaan': cleanName,
      'namaPerusahaanAsli': cleanName,
      'email': cleanEmail,
      'alamat': cleanAlamat,
      'deskripsi': cleanAbout,
      'about': cleanAbout,
      'aboutMe': cleanAbout,
      'about_me': cleanAbout,
    });

    return true;
  }

  Future<bool> changePassword({
    required String newPassword,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final idPerusahaan = prefs.getInt('user_id');
    final idAkunHrd = prefs.getInt('user_id_akun_hrd');
    final currentEmail = prefs.getString('user_email');

    if (SupabaseService.instance.isInitialized) {
      if (!await NetworkService.instance.isOnline()) {
        return false;
      }
      try {
        final client = SupabaseService.instance.client;
        final newHash = SupabaseService.hashPassword(newPassword);

        if (idAkunHrd != null) {
          await client
              .from('akun_hrd')
              .update({'password_hash': newHash})
              .eq('id_akun_hrd', idAkunHrd);
        } else if (currentEmail != null && currentEmail.isNotEmpty) {
          await client
              .from('akun_hrd')
              .update({'password_hash': newHash})
              .ilike('email', currentEmail);
        } else if (idPerusahaan != null) {
          await client
              .from('akun_hrd')
              .update({'password_hash': newHash})
              .eq('id_perusahaan', idPerusahaan);
        }
      } catch (_) {
        return false;
      }
    }

    final accIndex = _findCompanyAccountIndex(idPerusahaan, currentEmail);
    if (accIndex != -1) {
      dummyAccounts[accIndex]['password'] = newPassword;
    }
    return true;
  }

  Future<List<Map<String, dynamic>>> getAllPerusahaan() async {
    if (SupabaseService.instance.isInitialized) {
      final online = await NetworkService.instance.isOnline();
      if (online) {
        try {
          final rows = await SupabaseService.instance.client
              .from('perusahaan')
              .select('*, post_pekerjaan(id_post_pekerjaan, status)')
              .order('id_perusahaan', ascending: true);

          final formatted = rows
              .map((r) =>
                  _mapSupabaseCompanyRow(Map<String, dynamic>.from(r as Map)))
              .toList();

          await LocalDatabaseService.instance.savePerusahaanList(formatted);
          return formatted;
        } catch (_) {
          // Jatuh ke cache SQLite jika request jaringan gagal
        }
      }

      try {
        final cached =
            await LocalDatabaseService.instance.getCachedPerusahaanList();
        if (cached.isNotEmpty) return cached;
      } catch (_) {}
      return [];
    }

    // Mode fallback lokal / unit test
    if (!await NetworkService.instance.isOnline()) {
      try {
        final cached =
            await LocalDatabaseService.instance.getCachedPerusahaanList();
        if (cached.isNotEmpty) return cached;
      } catch (_) {}
    }

    final localList = _formatPerusahaanList();
    try {
      await LocalDatabaseService.instance.savePerusahaanList(localList);
    } catch (_) {}
    return localList;
  }

  Future<List<Map<String, dynamic>>> getPerusahaanByIDPerusahaan(
      int idperusahaan) async {
    if (SupabaseService.instance.isInitialized) {
      final online = await NetworkService.instance.isOnline();
      if (online) {
        try {
          final rows = await SupabaseService.instance.client
              .from('perusahaan')
              .select('*, post_pekerjaan(id_post_pekerjaan, status)')
              .eq('id_perusahaan', idperusahaan)
              .limit(1);

          if (rows.isEmpty) return [];
          final mapped = _mapSupabaseCompanyRow(
            Map<String, dynamic>.from(rows.first as Map),
          );
          await LocalDatabaseService.instance.upsertPerusahaan(mapped);
          return [mapped];
        } catch (_) {
          // Jatuh ke cache SQLite jika request jaringan gagal
        }
      }

      try {
        final cached = await LocalDatabaseService.instance
            .getCachedPerusahaanById(idperusahaan);
        return cached != null ? [cached] : [];
      } catch (_) {
        return [];
      }
    }

    // Mode fallback lokal / unit test
    if (!await NetworkService.instance.isOnline()) {
      try {
        final cached = await LocalDatabaseService.instance
            .getCachedPerusahaanById(idperusahaan);
        if (cached != null) return [cached];
      } catch (_) {}
    }

    final list = _formatPerusahaanList();
    final matched =
        list.where((p) => p['id_perusahaan'] == idperusahaan).toList();
    if (matched.isNotEmpty) {
      try {
        await LocalDatabaseService.instance.upsertPerusahaan(matched.first);
      } catch (_) {}
    }
    return matched;
  }

  Future<bool> createAccount(
    String email,
    String password,
    String namaPerusahaan, {
    String? username,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanCompanyName = namaPerusahaan.trim();
    final defaultAbout =
        '$cleanCompanyName adalah perusahaan industri manufaktur mitra RekanPabrik.';

    if (SupabaseService.instance.isInitialized) {
      if (!await NetworkService.instance.isOnline()) {
        return false;
      }

      try {
        final client = SupabaseService.instance.client;

        final dupHrdEmail = await client
            .from('akun_hrd')
            .select('id_akun_hrd')
            .ilike('email', cleanEmail)
            .limit(1);
        final dupPelamarEmail = await client
            .from('pelamar')
            .select('id_pelamar')
            .ilike('email', cleanEmail)
            .limit(1);

        if (dupHrdEmail.isNotEmpty || dupPelamarEmail.isNotEmpty) {
          return false;
        }

        final insertedCompany = await client
            .from('perusahaan')
            .insert({
              'nama': cleanCompanyName,
              'nama_perusahaan': cleanCompanyName,
              'email_kontak': email.trim(),
              'about': defaultAbout,
              'alamat': 'Kawasan Industri, Indonesia',
              'profile_pict': 'assets/img/logoRekanPabrik.png',
            })
            .select()
            .single();

        final int newCompanyId =
            (insertedCompany['id_perusahaan'] as num).toInt();

        String baseUsername = (username != null && username.trim().isNotEmpty)
            ? username.trim().toLowerCase()
            : cleanEmail.split('@').first;

        final dupHrdUser = await client
            .from('akun_hrd')
            .select('id_akun_hrd')
            .ilike('username', baseUsername)
            .limit(1);
        final dupPelamarUser = await client
            .from('pelamar')
            .select('id_pelamar')
            .ilike('username', baseUsername)
            .limit(1);

        if (dupHrdUser.isNotEmpty || dupPelamarUser.isNotEmpty) {
          baseUsername = '${baseUsername}_$newCompanyId';
        }

        await client.from('akun_hrd').insert({
          'id_perusahaan': newCompanyId,
          'username': baseUsername,
          'email': email.trim(),
          'password_hash': SupabaseService.hashPassword(password),
        });

        await LocalDatabaseService.instance.upsertPerusahaan(
          _mapSupabaseCompanyRow(insertedCompany),
        );

        return true;
      } catch (_) {
        return false;
      }
    }

    // Mode fallback lokal / unit test
    final emailExists = dummyAccounts.any(
      (acc) => acc['email']?.toString().toLowerCase() == cleanEmail,
    );
    if (emailExists) {
      return false;
    }

    int maxCompanyId = 0;
    for (final c in dummyPerusahaan) {
      final id = c['id'];
      if (id is int && id > maxCompanyId) {
        maxCompanyId = id;
      }
    }
    for (final acc in dummyAccounts) {
      final id = acc['id_perusahaan'];
      if (id is int && id > maxCompanyId) {
        maxCompanyId = id;
      }
    }
    final int newCompanyId = maxCompanyId + 1;

    String baseUsername = (username != null && username.trim().isNotEmpty)
        ? username.trim().toLowerCase()
        : cleanEmail.split('@').first;
    if (dummyAccounts.any(
        (acc) => acc['username']?.toString().toLowerCase() == baseUsername)) {
      baseUsername = '${baseUsername}_$newCompanyId';
    }

    dummyPerusahaan.add({
      'id': newCompanyId,
      'img': 'assets/img/logoRekanPabrik.png',
      'nama': cleanCompanyName,
      'namaPerusahaanAsli': cleanCompanyName,
      'about': defaultAbout,
      'alamat': 'Kawasan Industri, Indonesia',
      'jumlahLowongan': 0,
    });

    dummyAccounts.add({
      'id_perusahaan': newCompanyId,
      'name': cleanCompanyName,
      'nama_perusahaan': cleanCompanyName,
      'username': baseUsername,
      'email': email.trim(),
      'password': password,
      'role': 'HRD',
      'alamat': 'Kawasan Industri, Indonesia',
      'about': defaultAbout,
    });

    return true;
  }
}
