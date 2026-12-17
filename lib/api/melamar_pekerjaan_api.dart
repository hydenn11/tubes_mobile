import 'package:shared_preferences/shared_preferences.dart';
import 'package:rekanpabrik/api/posting_pekerjaan_api.dart';
import 'package:rekanpabrik/dummy/dummy_account.dart';
import 'package:rekanpabrik/dummy/dummy_perusahaan.dart';
import 'package:rekanpabrik/dummy/dummy_postingan_pekerjaan.dart';

class MelamarPekerjaanapi {
  final String apiUrl = 'dummy_mode';

  Future<List<Map<String, dynamic>>> gethistoryLamaran(int idPelamar) async {
    await Future.delayed(const Duration(milliseconds: 100));
    return Postingpekerjaanapi.dummyPelamar
        .where((item) => item['id_pelamar'] == idPelamar)
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<Map<String, dynamic>> lamarPekerjaan(
      int idPostPekerjaan, int idPelamar) async {
    await Future.delayed(const Duration(milliseconds: 150));

    final alreadyApplied = Postingpekerjaanapi.dummyPelamar.any(
      (item) =>
          item['id_pelamar'] == idPelamar &&
          item['id_post_pekerjaan'] == idPostPekerjaan,
    );
    if (alreadyApplied) {
      return {
        "success": false,
        "message": "Anda sudah mengajukan lamaran untuk lowongan ini.",
      };
    }

    final matchedJob = dummyPostPekerjaan.firstWhere(
      (j) => j['id_post_pekerjaan'] == idPostPekerjaan,
      orElse: () => <String, dynamic>{},
    );

    if (matchedJob.isEmpty) {
      return {
        "success": false,
        "message": "Data lowongan pekerjaan tidak ditemukan.",
      };
    }

    final jobStatus =
        (matchedJob['status'] ?? 'tersedia').toString().toLowerCase();
    if (jobStatus == 'ditutup') {
      return {
        "success": false,
        "message": "Maaf, lowongan pekerjaan ini sudah ditutup.",
      };
    }

    final int idPerusahaan = matchedJob['id_perusahaan'] ?? 1;
    final matchedCompany = dummyPerusahaan.firstWhere(
      (c) => c['id'] == idPerusahaan,
      orElse: () => <String, dynamic>{},
    );
    final String namaPerusahaan = (matchedCompany['namaPerusahaanAsli'] ??
            matchedCompany['nama'] ??
            'PT Manufaktur Industri')
        .toString();
    final String posisi =
        (matchedJob['posisi'] ?? 'Lowongan Pekerjaan Industri').toString();

    final prefs = await SharedPreferences.getInstance();
    final matchedAccount = dummyAccounts.firstWhere(
      (acc) => acc['id_pelamar'] == idPelamar,
      orElse: () => <String, dynamic>{},
    );

    final String firstName = prefs.getString('user_first_name') ??
        matchedAccount['first_name']?.toString() ??
        'Pelamar';
    final String lastName = prefs.getString('user_last_name') ??
        matchedAccount['last_name']?.toString() ??
        '';
    final String email = prefs.getString('user_email') ??
        matchedAccount['email']?.toString() ??
        'pelamar@rekanpabrik.com';
    final String profilePict = prefs.getString('user_profile_pict') ??
        matchedAccount['profile_pict']?.toString() ??
        'assets/img/defaultPict.png';
    final String cvPath = prefs.getString('user_curriculum_vitae') ??
        prefs.getString('user_cv') ??
        matchedAccount['curriculum_vitae']?.toString() ??
        matchedAccount['cv']?.toString() ??
        '';
    final String aboutMe = prefs.getString('user_about') ??
        matchedAccount['about']?.toString() ??
        'Pencari kerja industri manufaktur & pabrik.';
    final String phone = prefs.getString('user_phone') ??
        matchedAccount['phone']?.toString() ??
        '081234567890';
    final String alamat = prefs.getString('user_alamat') ??
        matchedAccount['alamat']?.toString() ??
        'Indonesia';

    int maxId = 0;
    for (final item in Postingpekerjaanapi.dummyPelamar) {
      final id = item['id_lamaran_pekerjaan'];
      if (id is int && id > maxId) {
        maxId = id;
      }
    }

    Postingpekerjaanapi.dummyPelamar.insert(0, {
      'id_lamaran_pekerjaan': maxId + 1,
      'id_pelamar': idPelamar,
      'id_post_pekerjaan': idPostPekerjaan,
      'id_perusahaan': idPerusahaan,
      'nama_perusahaan': namaPerusahaan,
      'posisi': posisi,
      'posisi_dilamar': posisi,
      'status_lamaran': 'diproses',
      'status': 'diproses',
      'createdAt': DateTime.now().toIso8601String(),
      'first_name': firstName,
      'last_name': lastName,
      'email': email,
      'profile_pict': profilePict,
      'link_cv': cvPath,
      'curriculum_vitae': cvPath,
      'about_me': aboutMe,
      'nomor_telpon': phone,
      'alamat': alamat,
    });

    return {
      "success": true,
      "message": "Lamaran ke $namaPerusahaan berhasil dikirim!",
    };
  }

  Future<Map<String, dynamic>> getDetailPostinganByIdPostingan(
      int idPostingan) async {
    await Future.delayed(const Duration(milliseconds: 100));

    final history = Postingpekerjaanapi.dummyPelamar.firstWhere(
      (element) => element['id_lamaran_pekerjaan'] == idPostingan,
      orElse: () => <String, dynamic>{},
    );

    if (history.isEmpty) {
      return {};
    }

    final statusVal =
        history['status_lamaran'] ?? history['status'] ?? 'diproses';
    return {
      'id_lamaran_pekerjaan': history['id_lamaran_pekerjaan'] ?? idPostingan,
      'id_post_pekerjaan': history['id_post_pekerjaan'],
      'nama_perusahaan': history['nama_perusahaan'] ?? 'PT Rekan Pabrik',
      'posisi': history['posisi'] ?? 'Operator Produksi',
      'status': statusVal,
      'status_lamaran': statusVal,
      'createdAt': history['createdAt'] ?? DateTime.now().toIso8601String(),
      'first_name': history['first_name'] ?? '',
      'last_name': history['last_name'] ?? '',
    };
  }

  Future<bool> ubahStatusPelamar(
    String status,
    int idLamaranPekerjaan,
  ) async {
    await Future.delayed(const Duration(milliseconds: 150));
    final pIndex = Postingpekerjaanapi.dummyPelamar.indexWhere(
        (element) => element['id_lamaran_pekerjaan'] == idLamaranPekerjaan);
    if (pIndex != -1) {
      Postingpekerjaanapi.dummyPelamar[pIndex]['status_lamaran'] = status;
      Postingpekerjaanapi.dummyPelamar[pIndex]['status'] = status;
      return true;
    }
    return false;
  }
}
