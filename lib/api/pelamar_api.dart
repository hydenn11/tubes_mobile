import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:rekanpabrik/dummy/dummy_account.dart';
import 'package:rekanpabrik/services/local_db_service.dart';
import 'package:rekanpabrik/services/network_service.dart';
import 'package:rekanpabrik/services/supabase_service.dart';

class Pelamarapi {
  final String apiUrl = 'hybrid_supabase';

  int _findPelamarAccountIndex(int idpelamar, String? currentEmail) {
    final idxById = dummyAccounts.indexWhere(
      (acc) => acc['id_pelamar'] == idpelamar,
    );
    if (idxById != -1) return idxById;

    if (currentEmail != null && currentEmail.isNotEmpty) {
      return dummyAccounts.indexWhere(
        (acc) =>
            acc['email']?.toString().toLowerCase() ==
            currentEmail.toLowerCase(),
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

  Future<void> _syncLocalProfilePatch(Map<String, dynamic> patch) async {
    try {
      final existing =
          await LocalDatabaseService.instance.getCachedUserProfile();
      if (existing != null) {
        final merged = <String, dynamic>{...existing, ...patch};
        await LocalDatabaseService.instance.saveUserProfile(merged);
      }
    } catch (_) {}
  }

  Future<bool> updateDataPelamar({
    required int idpelamar,
    required String firstname,
    required String lastname,
    required String email,
    required String aboutme,
  }) async {
    final cleanFirst = firstname.trim();
    final cleanLast = lastname.trim();
    final cleanEmail = email.trim();
    final cleanAbout = aboutme.trim();
    final combinedName =
        cleanLast.isNotEmpty ? '$cleanFirst $cleanLast' : cleanFirst;

    if (SupabaseService.instance.isInitialized) {
      if (!await NetworkService.instance.isOnline()) {
        return false;
      }
      try {
        await SupabaseService.instance.client
            .from('pelamar')
            .update({
              'first_name': cleanFirst,
              'last_name': cleanLast,
              'email': cleanEmail,
              'about': cleanAbout,
            })
            .eq('id_pelamar', idpelamar);
      } catch (_) {
        return false;
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final oldEmail = prefs.getString('user_email');

    await prefs.setString('user_name', combinedName);
    await prefs.setString('user_first_name', cleanFirst);
    await prefs.setString('user_last_name', cleanLast);
    await prefs.setString('user_email', cleanEmail);
    await prefs.setString('user_about', cleanAbout);

    final accIndex = _findPelamarAccountIndex(idpelamar, oldEmail);
    if (accIndex != -1) {
      dummyAccounts[accIndex]['name'] = combinedName;
      dummyAccounts[accIndex]['first_name'] = cleanFirst;
      dummyAccounts[accIndex]['last_name'] = cleanLast;
      dummyAccounts[accIndex]['email'] = cleanEmail;
      dummyAccounts[accIndex]['about'] = cleanAbout;
    }

    await _syncLocalProfilePatch({
      'nama': combinedName,
      'first_name': cleanFirst,
      'last_name': cleanLast,
      'email': cleanEmail,
      'about': cleanAbout,
      'aboutMe': cleanAbout,
      'about_me': cleanAbout,
    });

    return true;
  }

  Future<bool> updateProfilePicture({
    required int idpelamar,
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
        final ext = rawName.contains('.') ? rawName.split('.').last : 'jpg';
        final storagePath =
            'pelamar_${idpelamar}_${DateTime.now().millisecondsSinceEpoch}.$ext';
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
            .from('pelamar')
            .update({'profile_pict': publicUrl})
            .eq('id_pelamar', idpelamar);

        finalPicturePath = publicUrl;
      } catch (_) {
        return false;
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final currentEmail = prefs.getString('user_email');
    await prefs.setString('user_profile_pict', finalPicturePath);

    final accIndex = _findPelamarAccountIndex(idpelamar, currentEmail);
    if (accIndex != -1) {
      dummyAccounts[accIndex]['profile_pict'] = finalPicturePath;
    }

    await _syncLocalProfilePatch({
      'profile_pict': finalPicturePath,
      'img': finalPicturePath,
    });

    return true;
  }

  Future<bool> updateCV({
    required int idpelamar,
    required File imagePath,
  }) async {
    final fileName = imagePath.path.split(RegExp(r'[\\/]')).last;
    String finalCvUrl = imagePath.path;

    if (SupabaseService.instance.isInitialized) {
      if (!await NetworkService.instance.isOnline()) {
        return false;
      }
      try {
        final client = SupabaseService.instance.client;
        final safeName =
            fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
        final storagePath =
            'pelamar_${idpelamar}_${DateTime.now().millisecondsSinceEpoch}_$safeName';
        final bytes = await imagePath.readAsBytes();

        await client.storage.from('cv_documents').uploadBinary(
              storagePath,
              bytes,
              fileOptions: const FileOptions(
                upsert: true,
                contentType: 'application/pdf',
              ),
            );

        final publicUrl =
            client.storage.from('cv_documents').getPublicUrl(storagePath);
        await client
            .from('pelamar')
            .update({
              'cv_file_name': fileName,
              'cv_url': publicUrl,
            })
            .eq('id_pelamar', idpelamar);

        finalCvUrl = publicUrl;
      } catch (_) {
        return false;
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final currentEmail = prefs.getString('user_email');
    await prefs.setString('user_cv', fileName);
    await prefs.setString('user_curriculum_vitae', finalCvUrl);

    final accIndex = _findPelamarAccountIndex(idpelamar, currentEmail);
    if (accIndex != -1) {
      dummyAccounts[accIndex]['cv'] = fileName;
      dummyAccounts[accIndex]['curriculum_vitae'] = finalCvUrl;
    }

    await _syncLocalProfilePatch({
      'cv': fileName,
      'curriculum_vitae': finalCvUrl,
      'cv_path': finalCvUrl,
    });

    return true;
  }

  Future<bool> changePassword({
    required int idpelamar,
    required String newPassword,
  }) async {
    if (SupabaseService.instance.isInitialized) {
      if (!await NetworkService.instance.isOnline()) {
        return false;
      }
      try {
        await SupabaseService.instance.client
            .from('pelamar')
            .update({
              'password_hash': SupabaseService.hashPassword(newPassword),
            })
            .eq('id_pelamar', idpelamar);
      } catch (_) {
        return false;
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final currentEmail = prefs.getString('user_email');

    final accIndex = _findPelamarAccountIndex(idpelamar, currentEmail);
    if (accIndex != -1) {
      dummyAccounts[accIndex]['password'] = newPassword;
    }
    return true;
  }

  Future<Map<String, dynamic>> createAccount(
    String Fname,
    String Lname,
    String email,
    String password, {
    String? username,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final bool hasCustomUsername =
        username != null && username.trim().isNotEmpty;
    String cleanUsername = hasCustomUsername
        ? username.trim().toLowerCase()
        : cleanEmail.split('@').first;
    final cleanFirst = Fname.trim();
    final cleanLast = Lname.trim();

    if (SupabaseService.instance.isInitialized) {
      if (!await NetworkService.instance.isOnline()) {
        return {
          'status': false,
          'message':
              'Tidak ada koneksi internet. Hubungkan jaringan untuk mendaftar.',
        };
      }

      try {
        final client = SupabaseService.instance.client;

        final dupPelamarEmail = await client
            .from('pelamar')
            .select('id_pelamar')
            .ilike('email', cleanEmail)
            .limit(1);
        final dupHrdEmail = await client
            .from('akun_hrd')
            .select('id_akun_hrd')
            .ilike('email', cleanEmail)
            .limit(1);

        if (dupPelamarEmail.isNotEmpty || dupHrdEmail.isNotEmpty) {
          return {
            'status': false,
            'message': 'Email sudah terdaftar. Silakan gunakan email lain.',
          };
        }

        final dupPelamarUser = await client
            .from('pelamar')
            .select('id_pelamar')
            .ilike('username', cleanUsername)
            .limit(1);
        final dupHrdUser = await client
            .from('akun_hrd')
            .select('id_akun_hrd')
            .ilike('username', cleanUsername)
            .limit(1);

        if (dupPelamarUser.isNotEmpty || dupHrdUser.isNotEmpty) {
          if (hasCustomUsername) {
            return {
              'status': false,
              'message':
                  'Username sudah digunakan. Silakan pilih username lain.',
            };
          }
          cleanUsername =
              '${cleanUsername}_${DateTime.now().millisecondsSinceEpoch % 10000}';
        }

        await client.from('pelamar').insert({
          'username': cleanUsername,
          'email': email.trim(),
          'password_hash': SupabaseService.hashPassword(password),
          'first_name': cleanFirst,
          'last_name': cleanLast,
          'about': 'Pencari kerja industri manufaktur & pabrik.',
          'alamat': 'Indonesia',
        });

        return {
          'status': true,
          'message': 'Akun pelamar berhasil dibuat! Silakan masuk.',
        };
      } catch (_) {
        return {
          'status': false,
          'message': 'Gagal mendaftarkan akun ke server. Coba lagi.',
        };
      }
    }

    // Fallback mode lokal / unit test
    final emailTaken = dummyAccounts.any(
      (acc) => acc['email']?.toString().toLowerCase() == cleanEmail,
    );
    if (emailTaken) {
      return {
        'status': false,
        'message': 'Email sudah terdaftar. Silakan gunakan email lain.',
      };
    }

    final usernameTaken = dummyAccounts.any(
      (acc) => acc['username']?.toString().toLowerCase() == cleanUsername,
    );
    if (usernameTaken) {
      if (hasCustomUsername) {
        return {
          'status': false,
          'message': 'Username sudah digunakan. Silakan pilih username lain.',
        };
      }
      cleanUsername =
          '${cleanUsername}_${DateTime.now().millisecondsSinceEpoch % 10000}';
    }

    int maxPelamarId = 0;
    for (final acc in dummyAccounts) {
      final id = acc['id_pelamar'];
      if (id is int && id > maxPelamarId) {
        maxPelamarId = id;
      }
    }
    final int newId = maxPelamarId + 1;
    final combinedName =
        cleanLast.isNotEmpty ? '$cleanFirst $cleanLast' : cleanFirst;

    dummyAccounts.add({
      'id_pelamar': newId,
      'name': combinedName,
      'first_name': cleanFirst,
      'last_name': cleanLast,
      'username': cleanUsername,
      'email': email.trim(),
      'password': password,
      'role': 'pelamar',
      'alamat': 'Indonesia',
      'about': 'Pencari kerja industri manufaktur & pabrik.',
    });

    return {
      'status': true,
      'message': 'Akun pelamar berhasil dibuat! Silakan masuk.',
    };
  }
}
