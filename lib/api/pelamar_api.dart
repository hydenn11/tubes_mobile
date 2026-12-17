import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rekanpabrik/dummy/dummy_account.dart';

class Pelamarapi {
  final String apiUrl = 'dummy_mode';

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

  Future<bool> updateDataPelamar({
    required int idpelamar,
    required String firstname,
    required String lastname,
    required String email,
    required String aboutme,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final oldEmail = prefs.getString('user_email');
    final cleanFirst = firstname.trim();
    final cleanLast = lastname.trim();
    final combinedName =
        cleanLast.isNotEmpty ? '$cleanFirst $cleanLast' : cleanFirst;

    await prefs.setString('user_name', combinedName);
    await prefs.setString('user_first_name', cleanFirst);
    await prefs.setString('user_last_name', cleanLast);
    await prefs.setString('user_email', email.trim());
    await prefs.setString('user_about', aboutme.trim());

    final accIndex = _findPelamarAccountIndex(idpelamar, oldEmail);
    if (accIndex != -1) {
      dummyAccounts[accIndex]['name'] = combinedName;
      dummyAccounts[accIndex]['first_name'] = cleanFirst;
      dummyAccounts[accIndex]['last_name'] = cleanLast;
      dummyAccounts[accIndex]['email'] = email.trim();
      dummyAccounts[accIndex]['about'] = aboutme.trim();
    }
    return true;
  }

  Future<bool> updateProfilePicture({
    required int idpelamar,
    required File imagePath,
  }) async {
    await Future.delayed(const Duration(milliseconds: 150));
    final prefs = await SharedPreferences.getInstance();
    final currentEmail = prefs.getString('user_email');
    await prefs.setString('user_profile_pict', imagePath.path);

    final accIndex = _findPelamarAccountIndex(idpelamar, currentEmail);
    if (accIndex != -1) {
      dummyAccounts[accIndex]['profile_pict'] = imagePath.path;
    }
    return true;
  }

  Future<bool> updateCV({
    required int idpelamar,
    required File imagePath,
  }) async {
    await Future.delayed(const Duration(milliseconds: 150));
    final prefs = await SharedPreferences.getInstance();
    final currentEmail = prefs.getString('user_email');
    final fileName = imagePath.path.split(RegExp(r'[\\/]')).last;
    await prefs.setString('user_cv', fileName);
    await prefs.setString('user_curriculum_vitae', imagePath.path);

    final accIndex = _findPelamarAccountIndex(idpelamar, currentEmail);
    if (accIndex != -1) {
      dummyAccounts[accIndex]['cv'] = fileName;
      dummyAccounts[accIndex]['curriculum_vitae'] = imagePath.path;
    }
    return true;
  }

  Future<bool> changePassword({
    required int idpelamar,
    required String newPassword,
  }) async {
    await Future.delayed(const Duration(milliseconds: 150));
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
    await Future.delayed(const Duration(milliseconds: 200));

    final cleanEmail = email.trim().toLowerCase();
    final cleanUsername =
        (username != null && username.trim().isNotEmpty)
            ? username.trim().toLowerCase()
            : cleanEmail.split('@').first;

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
      return {
        'status': false,
        'message': 'Username sudah digunakan. Silakan pilih username lain.',
      };
    }

    int maxPelamarId = 0;
    for (final acc in dummyAccounts) {
      final id = acc['id_pelamar'];
      if (id is int && id > maxPelamarId) {
        maxPelamarId = id;
      }
    }
    final int newId = maxPelamarId + 1;
    final cleanFirst = Fname.trim();
    final cleanLast = Lname.trim();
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
