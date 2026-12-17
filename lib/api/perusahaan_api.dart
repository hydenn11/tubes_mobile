import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rekanpabrik/dummy/dummy_account.dart';
import 'package:rekanpabrik/dummy/dummy_perusahaan.dart';
import 'package:rekanpabrik/dummy/dummy_postingan_pekerjaan.dart';

class PerusahaanAPI {
  final String apiUrl = 'dummy_mode';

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
    if (idperusahaan != null) {
      final idxById = dummyAccounts.indexWhere(
        (acc) => acc['id_perusahaan'] == idperusahaan,
      );
      if (idxById != -1) return idxById;
    }
    if (currentEmail != null && currentEmail.isNotEmpty) {
      return dummyAccounts.indexWhere(
        (acc) =>
            acc['email']?.toString().toLowerCase() ==
            currentEmail.toLowerCase(),
      );
    }
    return -1;
  }

  Future<bool> updateProfilePicture({
    required int idperusahaan,
    required File imagePath,
  }) async {
    await Future.delayed(const Duration(milliseconds: 150));
    final prefs = await SharedPreferences.getInstance();
    final currentEmail = prefs.getString('user_email');
    await prefs.setString('user_profile_pict', imagePath.path);

    final accIndex = _findCompanyAccountIndex(idperusahaan, currentEmail);
    if (accIndex != -1) {
      dummyAccounts[accIndex]['profile_pict'] = imagePath.path;
    }
    final compIndex =
        dummyPerusahaan.indexWhere((c) => c['id'] == idperusahaan);
    if (compIndex != -1) {
      dummyPerusahaan[compIndex]['img'] = imagePath.path;
    }
    return true;
  }

  Future<bool> updateProfileData({
    required int idperusahaan,
    required String email,
    required String namaPerusahaan,
    required String tentangPerusahaan,
    required String alamatPerusahaan,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final oldEmail = prefs.getString('user_email');

    await prefs.setString('user_name', namaPerusahaan.trim());
    await prefs.setString('user_nama_perusahaan', namaPerusahaan.trim());
    await prefs.setString('user_email', email.trim());
    await prefs.setString('user_alamat', alamatPerusahaan.trim());
    await prefs.setString('user_about', tentangPerusahaan.trim());

    final accIndex = _findCompanyAccountIndex(idperusahaan, oldEmail);
    if (accIndex != -1) {
      dummyAccounts[accIndex]['name'] = namaPerusahaan.trim();
      dummyAccounts[accIndex]['nama_perusahaan'] = namaPerusahaan.trim();
      dummyAccounts[accIndex]['email'] = email.trim();
      dummyAccounts[accIndex]['alamat'] = alamatPerusahaan.trim();
      dummyAccounts[accIndex]['about'] = tentangPerusahaan.trim();
    }

    final compIndex =
        dummyPerusahaan.indexWhere((c) => c['id'] == idperusahaan);
    if (compIndex != -1) {
      dummyPerusahaan[compIndex]['nama'] = namaPerusahaan.trim();
      dummyPerusahaan[compIndex]['namaPerusahaanAsli'] = namaPerusahaan.trim();
      dummyPerusahaan[compIndex]['alamat'] = alamatPerusahaan.trim();
      dummyPerusahaan[compIndex]['about'] = tentangPerusahaan.trim();
    }
    return true;
  }

  Future<bool> changePassword({
    required String newPassword,
  }) async {
    await Future.delayed(const Duration(milliseconds: 150));
    final prefs = await SharedPreferences.getInstance();
    final idPerusahaan = prefs.getInt('user_id');
    final currentEmail = prefs.getString('user_email');

    final accIndex = _findCompanyAccountIndex(idPerusahaan, currentEmail);
    if (accIndex != -1) {
      dummyAccounts[accIndex]['password'] = newPassword;
    }
    return true;
  }

  Future<List<Map<String, dynamic>>> getAllPerusahaan() async {
    await Future.delayed(const Duration(milliseconds: 100));
    return _formatPerusahaanList();
  }

  Future<List<Map<String, dynamic>>> getPerusahaanByIDPerusahaan(
      int idperusahaan) async {
    await Future.delayed(const Duration(milliseconds: 100));
    final list = _formatPerusahaanList();
    final filtered =
        list.where((p) => p['id_perusahaan'] == idperusahaan).toList();
    if (filtered.isNotEmpty) {
      return filtered;
    }
    return [];
  }

  Future<bool> createAccount(
    String email,
    String password,
    String namaPerusahaan, {
    String? username,
  }) async {
    await Future.delayed(const Duration(milliseconds: 200));

    final cleanEmail = email.trim().toLowerCase();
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

    final cleanCompanyName = namaPerusahaan.trim();
    final defaultAbout =
        '$cleanCompanyName adalah perusahaan industri manufaktur mitra RekanPabrik.';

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
