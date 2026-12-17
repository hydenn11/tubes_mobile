import 'package:rekanpabrik/dummy/dummy_lamaran.dart';
import 'package:rekanpabrik/dummy/dummy_perusahaan.dart';
import 'package:rekanpabrik/dummy/dummy_postingan_pekerjaan.dart';

class Postingpekerjaanapi {
  final String apiUrl = 'dummy_mode';

  List<Map<String, dynamic>> _formatJobsList() {
    return dummyPostPekerjaan.map((item) {
      final idPost = item['id_post_pekerjaan'] ?? 1;
      final idPerusahaan = item['id_perusahaan'] ?? 1;
      final matchCompany = dummyPerusahaan.firstWhere(
        (c) => c['id'] == idPerusahaan,
        orElse: () => {
          'nama': 'PT Nusantara Sejahtera',
          'namaPerusahaanAsli': 'PT Nusantara Sejahtera'
        },
      );
      final namaPerusahaan = matchCompany['namaPerusahaanAsli'] ??
          matchCompany['nama'] ??
          'PT Nusantara Sejahtera';

      String createdAtStr = '2024-10-01T08:00:00.000';
      if (item['createdAt'] is DateTime) {
        createdAtStr = (item['createdAt'] as DateTime).toIso8601String();
      } else if (item['createdAt'] is String) {
        createdAtStr = item['createdAt'] as String;
      }

      return {
        'id_post_pekerjaan': idPost,
        'id_perusahaan': idPerusahaan,
        'posisi': item['posisi'] ?? 'Operator Produksi',
        'lokasi': item['lokasi'] ?? 'Cikarang, Jawa Barat',
        'tipe': item['tipe'] ?? 'Penuh Waktu',
        'gaji': item['gaji'] ?? 'Sesuai UMR/UMK',
        'bidang': item['bidang'] ?? 'Manufaktur & Pabrik',
        'job_details':
            item['job_details'] ?? 'Menjalankan operasional produksi sesuai SOP.',
        'requirements':
            item['requirements'] ?? 'Pendidikan minimal SMA/SMK sederajat.',
        'status': item['status'] ?? 'tersedia',
        'createdAt': createdAtStr,
        'nama_perusahaan': namaPerusahaan,
      };
    }).toList();
  }

  Future<List<Map<String, dynamic>>> getPostPekerjaan(int idPerusahaan) async {
    await Future.delayed(const Duration(milliseconds: 100));
    final list = _formatJobsList();
    return list.where((j) => j['id_perusahaan'] == idPerusahaan).toList();
  }

  Future<List<Map<String, dynamic>>> detailsJob(int idPostingan) async {
    await Future.delayed(const Duration(milliseconds: 100));
    final list = _formatJobsList();
    return list.where((j) => j['id_post_pekerjaan'] == idPostingan).toList();
  }

  Future<bool> postingPekerjaann(
    int idPerusahaan,
    String posisi,
    String lokasi,
    String jobDetails,
    String requirements, {
    String tipe = 'Penuh Waktu',
    String gaji = 'Sesuai UMR/UMK',
    String bidang = 'Manufaktur & Pabrik',
  }) async {
    await Future.delayed(const Duration(milliseconds: 150));
    int maxId = 0;
    for (final job in dummyPostPekerjaan) {
      final id = job['id_post_pekerjaan'];
      if (id is int && id > maxId) {
        maxId = id;
      }
    }

    dummyPostPekerjaan.insert(0, {
      'id_post_pekerjaan': maxId + 1,
      'id_perusahaan': idPerusahaan,
      'posisi': posisi.trim(),
      'lokasi': lokasi.trim(),
      'tipe': tipe.trim().isNotEmpty ? tipe.trim() : 'Penuh Waktu',
      'gaji': gaji.trim().isNotEmpty ? gaji.trim() : 'Sesuai UMR/UMK',
      'bidang': bidang.trim().isNotEmpty ? bidang.trim() : 'Manufaktur & Pabrik',
      'job_details': jobDetails.trim(),
      'requirements': requirements.trim(),
      'status': 'tersedia',
      'createdAt': DateTime.now(),
    });
    return true;
  }

  Future<bool> ubahStatusPekerjaann(int idPostPekerjaan, String status) async {
    await Future.delayed(const Duration(milliseconds: 150));
    final index = dummyPostPekerjaan.indexWhere(
        (element) => element['id_post_pekerjaan'] == idPostPekerjaan);
    if (index != -1) {
      dummyPostPekerjaan[index]['status'] = status;
      return true;
    }
    return false;
  }

  Future<List<Map<String, dynamic>>> getPelamarByCompanyId(
      int idPerusahaan) async {
    await Future.delayed(const Duration(milliseconds: 100));
    return dummyLamaran
        .where((item) => item['id_perusahaan'] == idPerusahaan)
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<Map<String, dynamic>> getDetailPelamar(int idLamaranPekerjaan) async {
    await Future.delayed(const Duration(milliseconds: 100));
    final match = dummyLamaran.firstWhere(
      (item) => item['id_lamaran_pekerjaan'] == idLamaranPekerjaan,
      orElse: () => {},
    );
    if (match.isNotEmpty) {
      final copy = Map<String, dynamic>.from(match);
      final statusVal = copy['status_lamaran'] ?? copy['status'] ?? 'diproses';
      final posisiVal =
          copy['posisi_dilamar'] ?? copy['posisi'] ?? 'Operator Produksi';
      final cvVal = copy['curriculum_vitae'] ?? copy['link_cv'];
      copy['status'] = statusVal;
      copy['status_lamaran'] = statusVal;
      copy['posisi'] = posisiVal;
      copy['posisi_dilamar'] = posisiVal;
      copy['curriculum_vitae'] = cvVal;
      copy['link_cv'] = cvVal;
      return copy;
    }
    return {};
  }

  Future<List<Map<String, dynamic>>> getAllPostPekerjaan() async {
    await Future.delayed(const Duration(milliseconds: 100));
    return _formatJobsList();
  }
}
