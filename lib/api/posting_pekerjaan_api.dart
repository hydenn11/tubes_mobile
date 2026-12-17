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
        'gaji': item['gaji'] ?? 'Rp 5.2 - 6.5 Juta',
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
    String gaji = 'Rp 5.2 - 6.5 Juta',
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
      'posisi': posisi,
      'lokasi': lokasi,
      'tipe': tipe,
      'gaji': gaji,
      'bidang': bidang,
      'job_details': jobDetails,
      'requirements': requirements,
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

  Future<bool> hapusPekerjaan(int idPostPekerjaan) async {
    await Future.delayed(const Duration(milliseconds: 150));
    final index = dummyPostPekerjaan.indexWhere(
        (element) => element['id_post_pekerjaan'] == idPostPekerjaan);
    if (index != -1) {
      dummyPostPekerjaan.removeAt(index);
      return true;
    }
    return false;
  }

  static final List<Map<String, dynamic>> dummyPelamar = [
    {
      'id_lamaran_pekerjaan': 1,
      'id_pelamar': 1,
      'id_post_pekerjaan': 1,
      'first_name': 'Rafif',
      'last_name': 'Purnomo',
      'email': 'rafif@gmail.com',
      'profile_pict': 'assets/img/defaultPict.png',
      'link_cv': 'CV_Rafif_Purnomo.pdf',
      'status_lamaran': 'diterima',
      'posisi_dilamar': 'Operator Produksi (Assembly)',
      'posisi': 'Operator Produksi (Assembly)',
      'nama_perusahaan': 'PT Astra Otoparts Tbk',
      'about_me':
          'Operator produksi berpengalaman dengan sertifikasi K3 dan pemahaman standar 5S.',
      'nomor_telpon': '081234567890',
      'alamat': 'Jl. Industri Manufaktur No. 10, Cikarang',
      'createdAt': '2024-10-15T08:30:00.000',
    },
    {
      'id_lamaran_pekerjaan': 2,
      'id_pelamar': 4,
      'id_post_pekerjaan': 1,
      'first_name': 'Budi',
      'last_name': 'Santoso',
      'email': 'budi@gmail.com',
      'profile_pict': 'assets/img/defaultPict.png',
      'link_cv': 'CV_Budi_Santoso.pdf',
      'status_lamaran': 'diproses',
      'posisi_dilamar': 'Operator Produksi (Assembly)',
      'posisi': 'Operator Produksi (Assembly)',
      'nama_perusahaan': 'PT Astra Otoparts Tbk',
      'about_me':
          'Lulusan SMK Teknik Otomotif dengan pengalaman perakitan komponen 2 tahun.',
      'nomor_telpon': '081288776655',
      'alamat': 'Cikarang Utara, Bekasi',
      'createdAt': '2024-10-16T09:15:00.000',
    },
    {
      'id_lamaran_pekerjaan': 3,
      'id_pelamar': 1,
      'id_post_pekerjaan': 2,
      'first_name': 'Rafif',
      'last_name': 'Purnomo',
      'email': 'rafif@gmail.com',
      'profile_pict': 'assets/img/defaultPict.png',
      'link_cv': 'CV_Rafif_Purnomo.pdf',
      'status_lamaran': 'ditolak',
      'posisi_dilamar': 'Teknisi Maintenance Mesin CNC',
      'posisi': 'Teknisi Maintenance Mesin CNC',
      'nama_perusahaan': 'PT Toyota Motor Manufacturing Indonesia',
      'about_me':
          'Operator produksi berpengalaman dengan sertifikasi K3 dan pemahaman standar 5S.',
      'nomor_telpon': '081234567890',
      'alamat': 'Jl. Industri Manufaktur No. 10, Cikarang',
      'createdAt': '2024-10-08T14:20:00.000',
    },
    {
      'id_lamaran_pekerjaan': 4,
      'id_pelamar': 5,
      'id_post_pekerjaan': 1,
      'first_name': 'Agus',
      'last_name': 'Pratama',
      'email': 'agus.pratama@gmail.com',
      'profile_pict': 'assets/img/defaultPict.png',
      'link_cv': 'CV_Agus_Pratama.pdf',
      'status_lamaran': 'diproses',
      'posisi_dilamar': 'Operator Produksi (Assembly)',
      'posisi': 'Operator Produksi (Assembly)',
      'nama_perusahaan': 'PT Astra Otoparts Tbk',
      'about_me':
          'Berpengalaman bekerja sistem 3 shift di lini produksi komponen kendaraan.',
      'nomor_telpon': '081355667788',
      'alamat': 'Tambun Selatan, Bekasi',
      'createdAt': '2024-10-18T14:20:00.000',
    },
    {
      'id_lamaran_pekerjaan': 5,
      'id_pelamar': 1,
      'id_post_pekerjaan': 3,
      'first_name': 'Rafif',
      'last_name': 'Purnomo',
      'email': 'rafif@gmail.com',
      'profile_pict': 'assets/img/defaultPict.png',
      'link_cv': 'CV_Rafif_Purnomo.pdf',
      'status_lamaran': 'diproses',
      'posisi_dilamar': 'Quality Control (QC) Inspector',
      'posisi': 'Quality Control (QC) Inspector',
      'nama_perusahaan': 'PT Mayora Indah Tbk',
      'about_me':
          'Operator produksi berpengalaman dengan sertifikasi K3 dan pemahaman standar 5S.',
      'nomor_telpon': '081234567890',
      'alamat': 'Jl. Industri Manufaktur No. 10, Cikarang',
      'createdAt': '2024-10-12T10:00:00.000',
    },
    {
      'id_lamaran_pekerjaan': 6,
      'id_pelamar': 6,
      'id_post_pekerjaan': 2,
      'first_name': 'Hendra',
      'last_name': 'Kusuma',
      'email': 'hendra.kusuma@gmail.com',
      'profile_pict': 'assets/img/defaultPict.png',
      'link_cv': 'CV_Hendra_Kusuma.pdf',
      'status_lamaran': 'diproses',
      'posisi_dilamar': 'Teknisi Maintenance Mesin CNC',
      'posisi': 'Teknisi Maintenance Mesin CNC',
      'nama_perusahaan': 'PT Toyota Motor Manufacturing Indonesia',
      'about_me':
          'D3 Mekatronika dengan keahlian troubleshooting PLC dan mesin CNC.',
      'nomor_telpon': '081299887766',
      'alamat': 'Telukjambe Timur, Karawang',
      'createdAt': '2024-10-20T13:45:00.000',
    },
  ];

  Future<List<Map<String, dynamic>>> getPelamarByCompanyId(
      int idPerusahaan) async {
    await Future.delayed(const Duration(milliseconds: 100));
    final companyJobIds = dummyPostPekerjaan
        .where((j) => (j['id_perusahaan'] ?? 1) == idPerusahaan)
        .map((j) => j['id_post_pekerjaan'])
        .toSet();

    return dummyPelamar
        .where((p) =>
            companyJobIds.contains(p['id_post_pekerjaan']) ||
            p['id_perusahaan'] == idPerusahaan)
        .map((p) => Map<String, dynamic>.from(p))
        .toList();
  }

  Future<List<Map<String, dynamic>>> getPelamarByJob(
      int idPostPekerjaan, String jobTitle) async {
    await Future.delayed(const Duration(milliseconds: 100));
    final matchById = dummyPelamar
        .where((p) => p['id_post_pekerjaan'] == idPostPekerjaan)
        .map((p) => Map<String, dynamic>.from(p))
        .toList();
    if (matchById.isNotEmpty) return matchById;

    final jobTitleClean = jobTitle.trim().toLowerCase();
    return dummyPelamar
        .where((p) {
          final pos = (p['posisi_dilamar'] ?? p['posisi'] ?? '')
              .toString()
              .trim()
              .toLowerCase();
          return pos == jobTitleClean;
        })
        .map((p) => Map<String, dynamic>.from(p))
        .toList();
  }

  Future<Map<String, dynamic>> getDetailPelamar(int idLamaranPekerjaan) async {
    await Future.delayed(const Duration(milliseconds: 100));
    final match = dummyPelamar.firstWhere(
      (p) => p['id_lamaran_pekerjaan'] == idLamaranPekerjaan,
      orElse: () => dummyPelamar.first,
    );
    return {
      ...match,
      'about_me': match['about_me'] ??
          'Lulusan dengan pengalaman di manufaktur industri dan pemahaman SOP & K3 yang baik.',
      'nomor_telpon': match['nomor_telpon'] ?? '081234567890',
      'alamat': match['alamat'] ?? 'Jl. Industri No. 10, Cikarang',
    };
  }

  Future<List<Map<String, dynamic>>> getAllPostPekerjaan() async {
    await Future.delayed(const Duration(milliseconds: 100));
    return _formatJobsList();
  }
}
