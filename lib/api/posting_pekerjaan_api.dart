import 'package:rekanpabrik/api/melamar_pekerjaan_api.dart';
import 'package:rekanpabrik/dummy/dummy_perusahaan.dart';
import 'package:rekanpabrik/dummy/dummy_postingan_pekerjaan.dart';
import 'package:rekanpabrik/services/local_db_service.dart';
import 'package:rekanpabrik/services/network_service.dart';
import 'package:rekanpabrik/services/supabase_service.dart';

class Postingpekerjaanapi {
  final String apiUrl = 'hybrid_supabase';

  Map<String, dynamic> _mapSupabaseJobRow(Map<String, dynamic> row) {
    final int idPost = (row['id_post_pekerjaan'] as num).toInt();
    final int idPerusahaan = (row['id_perusahaan'] as num?)?.toInt() ?? 1;

    final Map<String, dynamic> company = row['perusahaan'] is Map
        ? Map<String, dynamic>.from(row['perusahaan'] as Map)
        : <String, dynamic>{};

    final String namaPerusahaan = (company['nama_perusahaan'] ??
            company['nama'] ??
            row['nama_perusahaan'] ??
            'Perusahaan Industri')
        .toString()
        .trim();

    final String imgPerusahaan = (company['profile_pict'] ??
            row['img_perusahaan'] ??
            'assets/img/logoRekanPabrik.png')
        .toString();

    String createdAtStr = DateTime.now().toIso8601String();
    final rawCreated = row['created_at'] ?? row['createdAt'];
    if (rawCreated is DateTime) {
      createdAtStr = rawCreated.toIso8601String();
    } else if (rawCreated != null) {
      createdAtStr = rawCreated.toString();
    }

    return {
      'id_post_pekerjaan': idPost,
      'id_perusahaan': idPerusahaan,
      'posisi': (row['posisi'] ?? 'Operator Produksi').toString(),
      'lokasi': (row['lokasi'] ?? 'Kawasan Industri').toString(),
      'tipe': (row['tipe'] ?? 'Penuh Waktu').toString(),
      'gaji': (row['gaji'] ?? 'Rp 5.2 - 6.5 Juta').toString(),
      'bidang': (row['bidang'] ?? 'Manufaktur & Pabrik').toString(),
      'job_details':
          (row['job_details'] ?? 'Menjalankan operasional produksi sesuai SOP.')
              .toString(),
      'requirements':
          (row['requirements'] ?? 'Pendidikan minimal SMA/SMK sederajat.')
              .toString(),
      'status': (row['status'] ?? 'tersedia').toString(),
      'createdAt': createdAtStr,
      'nama_perusahaan': namaPerusahaan,
      'company_name': namaPerusahaan,
      'img_perusahaan': imgPerusahaan,
    };
  }

  List<Map<String, dynamic>> _formatJobsList() {
    return dummyPostPekerjaan.map((item) {
      final idPost = item['id_post_pekerjaan'] ?? 1;
      final idPerusahaan = item['id_perusahaan'] ?? 1;
      final matchCompany = dummyPerusahaan.firstWhere(
        (c) => c['id'] == idPerusahaan,
        orElse: () => {
          'nama': 'PT Nusantara Sejahtera',
          'namaPerusahaanAsli': 'PT Nusantara Sejahtera',
          'img': 'assets/img/logoRekanPabrik.png',
        },
      );
      final namaPerusahaan = matchCompany['namaPerusahaanAsli'] ??
          matchCompany['nama'] ??
          'PT Nusantara Sejahtera';
      final imgPerusahaan =
          matchCompany['img'] ?? 'assets/img/logoRekanPabrik.png';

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
        'company_name': namaPerusahaan,
        'img_perusahaan': imgPerusahaan,
      };
    }).toList();
  }

  Future<List<Map<String, dynamic>>> getAllPostPekerjaan() async {
    if (SupabaseService.instance.isInitialized) {
      final online = await NetworkService.instance.isOnline();
      if (online) {
        try {
          final rows = await SupabaseService.instance.client
              .from('post_pekerjaan')
              .select('*, perusahaan(nama, nama_perusahaan, profile_pict)')
              .order('id_post_pekerjaan', ascending: false);

          final mapped = rows
              .map((r) => _mapSupabaseJobRow(Map<String, dynamic>.from(r as Map)))
              .toList();

          await LocalDatabaseService.instance.saveAllPostPekerjaan(mapped);
          return mapped;
        } catch (_) {
          // Jatuh ke cache SQLite jika request jaringan gagal
        }
      }

      try {
        return await LocalDatabaseService.instance.getCachedAllPostPekerjaan();
      } catch (_) {
        return [];
      }
    }

    // Mode fallback lokal / unit test
    if (!await NetworkService.instance.isOnline()) {
      try {
        final cached =
            await LocalDatabaseService.instance.getCachedAllPostPekerjaan();
        if (cached.isNotEmpty) return cached;
      } catch (_) {}
    }

    final list = _formatJobsList();
    try {
      await LocalDatabaseService.instance.saveAllPostPekerjaan(list);
    } catch (_) {}
    return list;
  }

  Future<List<Map<String, dynamic>>> getPostPekerjaan(int idPerusahaan) async {
    if (SupabaseService.instance.isInitialized) {
      final online = await NetworkService.instance.isOnline();
      if (online) {
        try {
          final rows = await SupabaseService.instance.client
              .from('post_pekerjaan')
              .select('*, perusahaan(nama, nama_perusahaan, profile_pict)')
              .eq('id_perusahaan', idPerusahaan)
              .order('id_post_pekerjaan', ascending: false);

          final mapped = rows
              .map((r) => _mapSupabaseJobRow(Map<String, dynamic>.from(r as Map)))
              .toList();

          await LocalDatabaseService.instance
              .saveCompanyPostPekerjaan(idPerusahaan, mapped);
          return mapped;
        } catch (_) {
          // Jatuh ke cache SQLite jika request jaringan gagal
        }
      }

      try {
        return await LocalDatabaseService.instance
            .getCachedPostPekerjaanByCompany(idPerusahaan);
      } catch (_) {
        return [];
      }
    }

    // Mode fallback lokal / unit test
    if (!await NetworkService.instance.isOnline()) {
      try {
        final cached = await LocalDatabaseService.instance
            .getCachedPostPekerjaanByCompany(idPerusahaan);
        if (cached.isNotEmpty) return cached;
      } catch (_) {}
    }

    final list = _formatJobsList()
        .where((j) => j['id_perusahaan'] == idPerusahaan)
        .toList();
    try {
      await LocalDatabaseService.instance
          .saveCompanyPostPekerjaan(idPerusahaan, list);
    } catch (_) {}
    return list;
  }

  Future<List<Map<String, dynamic>>> detailsJob(int idPostingan) async {
    if (SupabaseService.instance.isInitialized) {
      final online = await NetworkService.instance.isOnline();
      if (online) {
        try {
          final rows = await SupabaseService.instance.client
              .from('post_pekerjaan')
              .select('*, perusahaan(nama, nama_perusahaan, profile_pict)')
              .eq('id_post_pekerjaan', idPostingan)
              .limit(1);

          if (rows.isEmpty) return [];
          final mapped = _mapSupabaseJobRow(
            Map<String, dynamic>.from(rows.first as Map),
          );
          await LocalDatabaseService.instance.upsertPostPekerjaan(mapped);
          return [mapped];
        } catch (_) {
          // Jatuh ke cache SQLite jika request jaringan gagal
        }
      }

      try {
        final cached = await LocalDatabaseService.instance
            .getCachedPostPekerjaanById(idPostingan);
        return cached != null ? [cached] : [];
      } catch (_) {
        return [];
      }
    }

    // Mode fallback lokal / unit test
    if (!await NetworkService.instance.isOnline()) {
      try {
        final cached = await LocalDatabaseService.instance
            .getCachedPostPekerjaanById(idPostingan);
        if (cached != null) return [cached];
      } catch (_) {}
    }

    final list = _formatJobsList()
        .where((j) => j['id_post_pekerjaan'] == idPostingan)
        .toList();
    if (list.isNotEmpty) {
      try {
        await LocalDatabaseService.instance.upsertPostPekerjaan(list.first);
      } catch (_) {}
    }
    return list;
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
    if (SupabaseService.instance.isInitialized) {
      if (!await NetworkService.instance.isOnline()) {
        return false;
      }
      try {
        final inserted = await SupabaseService.instance.client
            .from('post_pekerjaan')
            .insert({
              'id_perusahaan': idPerusahaan,
              'posisi': posisi.trim(),
              'lokasi': lokasi.trim(),
              'tipe': tipe.trim(),
              'gaji': gaji.trim(),
              'bidang': bidang.trim(),
              'job_details': jobDetails.trim(),
              'requirements': requirements.trim(),
              'status': 'tersedia',
            })
            .select('*, perusahaan(nama, nama_perusahaan, profile_pict)')
            .single();

        final mapped = _mapSupabaseJobRow(Map<String, dynamic>.from(inserted));
        await LocalDatabaseService.instance.upsertPostPekerjaan(mapped);
        return true;
      } catch (_) {
        return false;
      }
    }

    // Mode fallback lokal / unit test
    int maxId = 0;
    for (final job in dummyPostPekerjaan) {
      final id = job['id_post_pekerjaan'];
      if (id is int && id > maxId) {
        maxId = id;
      }
    }
    final newId = maxId + 1;
    final now = DateTime.now();

    dummyPostPekerjaan.insert(0, {
      'id_post_pekerjaan': newId,
      'id_perusahaan': idPerusahaan,
      'posisi': posisi,
      'lokasi': lokasi,
      'tipe': tipe,
      'gaji': gaji,
      'bidang': bidang,
      'job_details': jobDetails,
      'requirements': requirements,
      'status': 'tersedia',
      'createdAt': now,
    });

    final formatted = _formatJobsList()
        .where((j) => j['id_post_pekerjaan'] == newId)
        .toList();
    if (formatted.isNotEmpty) {
      try {
        await LocalDatabaseService.instance
            .upsertPostPekerjaan(formatted.first);
      } catch (_) {}
    }
    return true;
  }

  Future<bool> ubahStatusPekerjaann(int idPostPekerjaan, String status) async {
    if (SupabaseService.instance.isInitialized) {
      if (!await NetworkService.instance.isOnline()) {
        return false;
      }
      try {
        final updatedRows = await SupabaseService.instance.client
            .from('post_pekerjaan')
            .update({'status': status})
            .eq('id_post_pekerjaan', idPostPekerjaan)
            .select('*, perusahaan(nama, nama_perusahaan, profile_pict)');

        if (updatedRows.isEmpty) return false;
        final mapped = _mapSupabaseJobRow(
          Map<String, dynamic>.from(updatedRows.first as Map),
        );
        await LocalDatabaseService.instance.upsertPostPekerjaan(mapped);
        return true;
      } catch (_) {
        return false;
      }
    }

    final index = dummyPostPekerjaan.indexWhere(
        (element) => element['id_post_pekerjaan'] == idPostPekerjaan);
    if (index != -1) {
      dummyPostPekerjaan[index]['status'] = status;
      final formatted = _formatJobsList()
          .where((j) => j['id_post_pekerjaan'] == idPostPekerjaan)
          .toList();
      if (formatted.isNotEmpty) {
        try {
          await LocalDatabaseService.instance
              .upsertPostPekerjaan(formatted.first);
        } catch (_) {}
      }
      return true;
    }
    return false;
  }

  Future<bool> hapusPekerjaan(int idPostPekerjaan) async {
    if (SupabaseService.instance.isInitialized) {
      if (!await NetworkService.instance.isOnline()) {
        return false;
      }
      try {
        await SupabaseService.instance.client
            .from('post_pekerjaan')
            .delete()
            .eq('id_post_pekerjaan', idPostPekerjaan);

        await LocalDatabaseService.instance
            .deleteCachedPostPekerjaan(idPostPekerjaan);
        return true;
      } catch (_) {
        return false;
      }
    }

    final index = dummyPostPekerjaan.indexWhere(
        (element) => element['id_post_pekerjaan'] == idPostPekerjaan);
    if (index != -1) {
      dummyPostPekerjaan.removeAt(index);
      try {
        await LocalDatabaseService.instance
            .deleteCachedPostPekerjaan(idPostPekerjaan);
      } catch (_) {}
      return true;
    }
    return false;
  }

  // ---------------------------------------------------------------------------
  // DATA LAMARAN / PELAMAR (Akan diintegrasikan penuh ke Supabase pada Tahap 4)
  // ---------------------------------------------------------------------------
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
    if (SupabaseService.instance.isInitialized) {
      final online = await NetworkService.instance.isOnline();
      if (online) {
        try {
          final rows = await SupabaseService.instance.client
              .from('lamaran_pekerjaan')
              .select(
                  '*, pelamar(*), post_pekerjaan!inner(*, perusahaan(id_perusahaan, nama, nama_perusahaan, profile_pict))')
              .eq('post_pekerjaan.id_perusahaan', idPerusahaan)
              .order('id_lamaran_pekerjaan', ascending: false);

          final mapped = rows
              .map((r) => MelamarPekerjaanapi.mapSupabaseLamaranRow(
                  Map<String, dynamic>.from(r as Map)))
              .toList();

          await LocalDatabaseService.instance
              .saveLamaranForCompany(idPerusahaan, mapped);
          return mapped;
        } catch (_) {
          // Jatuh ke cache SQLite jika request jaringan gagal
        }
      }

      try {
        return await LocalDatabaseService.instance
            .getCachedLamaranByCompany(idPerusahaan);
      } catch (_) {
        return [];
      }
    }

    // Mode fallback lokal / unit test
    if (!await NetworkService.instance.isOnline()) {
      try {
        final cached = await LocalDatabaseService.instance
            .getCachedLamaranByCompany(idPerusahaan);
        if (cached.isNotEmpty) return cached;
      } catch (_) {}
    }

    final companyJobs = await getPostPekerjaan(idPerusahaan);
    final companyJobIds =
        companyJobs.map((j) => j['id_post_pekerjaan']).toSet();

    for (final j in dummyPostPekerjaan) {
      if ((j['id_perusahaan'] ?? 1) == idPerusahaan) {
        companyJobIds.add(j['id_post_pekerjaan']);
      }
    }

    final result = dummyPelamar
        .where((p) =>
            companyJobIds.contains(p['id_post_pekerjaan']) ||
            p['id_perusahaan'] == idPerusahaan)
        .map((p) => <String, dynamic>{
              ...p,
              'id_perusahaan': idPerusahaan,
            })
        .toList();

    try {
      await LocalDatabaseService.instance
          .saveLamaranForCompany(idPerusahaan, result);
    } catch (_) {}

    return result;
  }

  Future<List<Map<String, dynamic>>> getPelamarByJob(
      int idPostPekerjaan, String jobTitle) async {
    if (SupabaseService.instance.isInitialized) {
      final online = await NetworkService.instance.isOnline();
      if (online) {
        try {
          final rows = await SupabaseService.instance.client
              .from('lamaran_pekerjaan')
              .select(MelamarPekerjaanapi.lamaranSelectQuery)
              .eq('id_post_pekerjaan', idPostPekerjaan)
              .order('id_lamaran_pekerjaan', ascending: false);

          final mapped = rows
              .map((r) => MelamarPekerjaanapi.mapSupabaseLamaranRow(
                  Map<String, dynamic>.from(r as Map)))
              .toList();

          for (final item in mapped) {
            await LocalDatabaseService.instance.upsertLamaran(item);
          }
          return mapped;
        } catch (_) {
          // Jatuh ke cache SQLite jika request jaringan gagal
        }
      }

      try {
        return await LocalDatabaseService.instance
            .getCachedLamaranByJob(idPostPekerjaan);
      } catch (_) {
        return [];
      }
    }

    // Mode fallback lokal / unit test
    if (!await NetworkService.instance.isOnline()) {
      try {
        final cached = await LocalDatabaseService.instance
            .getCachedLamaranByJob(idPostPekerjaan);
        if (cached.isNotEmpty) return cached;
      } catch (_) {}
    }

    final matchById = dummyPelamar
        .where((p) => p['id_post_pekerjaan'] == idPostPekerjaan)
        .map((p) => Map<String, dynamic>.from(p))
        .toList();
    if (matchById.isNotEmpty) {
      try {
        for (final item in matchById) {
          await LocalDatabaseService.instance.upsertLamaran(item);
        }
      } catch (_) {}
      return matchById;
    }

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
    if (SupabaseService.instance.isInitialized) {
      final online = await NetworkService.instance.isOnline();
      if (online) {
        try {
          final rows = await SupabaseService.instance.client
              .from('lamaran_pekerjaan')
              .select(MelamarPekerjaanapi.lamaranSelectQuery)
              .eq('id_lamaran_pekerjaan', idLamaranPekerjaan)
              .limit(1);

          if (rows.isNotEmpty) {
            final mapped = MelamarPekerjaanapi.mapSupabaseLamaranRow(
              Map<String, dynamic>.from(rows.first as Map),
            );
            await LocalDatabaseService.instance.upsertLamaran(mapped);
            return mapped;
          }
        } catch (_) {
          // Jatuh ke cache SQLite jika request jaringan gagal
        }
      }

      final cached = await LocalDatabaseService.instance
          .getCachedLamaranById(idLamaranPekerjaan);
      if (cached != null) return cached;
      throw StateError('Data kandidat tidak ditemukan pada cache lokal.');
    }

    // Mode fallback lokal / unit test
    if (!await NetworkService.instance.isOnline()) {
      final cached = await LocalDatabaseService.instance
          .getCachedLamaranById(idLamaranPekerjaan);
      if (cached != null) return cached;
    }

    final match = dummyPelamar.firstWhere(
      (p) => p['id_lamaran_pekerjaan'] == idLamaranPekerjaan,
      orElse: () => dummyPelamar.first,
    );
    final enriched = {
      ...match,
      'about_me': match['about_me'] ??
          'Lulusan dengan pengalaman di manufaktur industri dan pemahaman SOP & K3 yang baik.',
      'nomor_telpon': match['nomor_telpon'] ?? '081234567890',
      'alamat': match['alamat'] ?? 'Jl. Industri No. 10, Cikarang',
    };
    try {
      await LocalDatabaseService.instance.upsertLamaran(enriched);
    } catch (_) {}
    return enriched;
  }
}
