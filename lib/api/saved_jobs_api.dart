import 'package:rekanpabrik/dummy/dummy_perusahaan.dart';
import 'package:rekanpabrik/dummy/dummy_postingan_pekerjaan.dart';
import 'package:rekanpabrik/services/local_db_service.dart';
import 'package:rekanpabrik/services/network_service.dart';
import 'package:rekanpabrik/services/supabase_service.dart';

class SavedJobsApi {
  final String apiUrl = 'hybrid_supabase';

  static final List<Map<String, dynamic>> _dummySaved = [
    {
      'id_saved_jobs': 1,
      'id_pelamar': 1,
      'id_post_pekerjaan': 1,
      'posisi': 'Operator Produksi (Assembly)',
      'lokasi': 'Kawasan GIIC Cikarang',
      'job_details':
          'Melakukan perakitan komponen suku cadang otomotif di lini perakitan conveyor sesuai instruksi kerja (SOP), menjaga target ritme produksi harian, dan menerapkan prinsip 5S di area workshop.',
      'requirements':
          'Lulusan SMK/SMA sederajat (Teknik Otomotif/Mesin diutamakan). Usia 18-24 tahun, teliti, tidak buta warna, dan siap bekerja sistem 3 shift.',
      'status': 'tersedia',
      'createdAt': '2024-10-01T08:00:00.000',
    },
    {
      'id_saved_jobs': 2,
      'id_pelamar': 1,
      'id_post_pekerjaan': 2,
      'posisi': 'Teknisi Maintenance Mesin CNC',
      'lokasi': 'Kawasan KIIC Karawang',
      'job_details':
          'Melakukan perawatan preventif dan perbaikan mesin bubut/milling CNC, trouble-shooting sistem pneumatik & hidrolik, serta meminimalkan downtime mesin di lini produksi otomotif.',
      'requirements':
          'Pendidikan D3/SMK Teknik Mesin / Mekatronika. Pengalaman minimal 1 tahun merawat mesin industri, mampu membaca wiring diagram & PLC dasar.',
      'status': 'tersedia',
      'createdAt': '2024-10-02T09:00:00.000',
    },
  ];

  Map<String, dynamic> _mapSupabaseSavedRow(Map<String, dynamic> row) {
    final int idSaved = (row['id_saved_jobs'] as num).toInt();
    final int idPelamar = (row['id_pelamar'] as num).toInt();
    final int idPost = (row['id_post_pekerjaan'] as num).toInt();

    final Map<String, dynamic> job = row['post_pekerjaan'] is Map
        ? Map<String, dynamic>.from(row['post_pekerjaan'] as Map)
        : <String, dynamic>{};

    final Map<String, dynamic> comp = job['perusahaan'] is Map
        ? Map<String, dynamic>.from(job['perusahaan'] as Map)
        : <String, dynamic>{};

    final String companyName = (comp['nama_perusahaan'] ??
            comp['nama'] ??
            row['company_name'] ??
            'Pabrik Industri')
        .toString()
        .trim();

    return {
      'id_saved_jobs': idSaved,
      'id_pelamar': idPelamar,
      'id_post_pekerjaan': idPost,
      'posisi': (job['posisi'] ?? row['posisi'] ?? 'Lowongan Manufaktur')
          .toString(),
      'lokasi':
          (job['lokasi'] ?? row['lokasi'] ?? 'Kawasan Industri').toString(),
      'company_name': companyName,
      'nama_perusahaan': companyName,
      'tipe': (job['tipe'] ?? row['tipe'] ?? 'Penuh Waktu').toString(),
      'gaji': (job['gaji'] ?? row['gaji'] ?? 'Sesuai UMR').toString(),
      'bidang': (job['bidang'] ?? row['bidang'] ?? 'Manufaktur & Pabrik')
          .toString(),
      'job_details':
          (job['job_details'] ?? row['job_details'] ?? '').toString(),
      'requirements':
          (job['requirements'] ?? row['requirements'] ?? '').toString(),
      'status': (job['status'] ?? row['status'] ?? 'tersedia').toString(),
      'createdAt':
          (row['created_at'] ?? row['createdAt'] ?? DateTime.now().toIso8601String())
              .toString(),
    };
  }

  List<Map<String, dynamic>> _enrichLocalSaved(int idPelamar) {
    return _dummySaved
        .where((s) => s['id_pelamar'] == idPelamar)
        .map((raw) {
          final int jobId = (raw['id_post_pekerjaan'] ?? 0) as int;
          final matchedJob = dummyPostPekerjaan.firstWhere(
            (j) => j['id_post_pekerjaan'] == jobId,
            orElse: () => <String, dynamic>{},
          );

          String compName = (raw['company_name'] ?? 'Pabrik Industri').toString();
          if (matchedJob.isNotEmpty) {
            final int compId = (matchedJob['id_perusahaan'] ?? 0) as int;
            final matchedComp = dummyPerusahaan.firstWhere(
              (p) => p['id'] == compId,
              orElse: () => <String, dynamic>{},
            );
            if (matchedComp.isNotEmpty) {
              compName = (matchedComp['namaPerusahaanAsli'] ??
                      matchedComp['nama'] ??
                      compName)
                  .toString();
            }
          }

          return <String, dynamic>{
            'id_saved_jobs': raw['id_saved_jobs'],
            'id_pelamar': idPelamar,
            'id_post_pekerjaan': jobId,
            'posisi': matchedJob['posisi'] ?? raw['posisi'] ?? 'Lowongan Manufaktur',
            'lokasi': matchedJob['lokasi'] ?? raw['lokasi'] ?? 'Kawasan Industri',
            'company_name': compName,
            'nama_perusahaan': compName,
            'tipe': matchedJob['tipe'] ?? raw['tipe'] ?? 'Penuh Waktu',
            'gaji': matchedJob['gaji'] ?? raw['gaji'] ?? 'Sesuai UMR',
            'bidang':
                matchedJob['bidang'] ?? raw['bidang'] ?? 'Manufaktur & Pabrik',
            'job_details':
                matchedJob['job_details'] ?? raw['job_details'] ?? '',
            'requirements':
                matchedJob['requirements'] ?? raw['requirements'] ?? '',
            'status': matchedJob['status'] ?? raw['status'] ?? 'tersedia',
            'createdAt':
                raw['createdAt'] ?? DateTime.now().toIso8601String(),
          };
        })
        .toList();
  }

  int _nextSavedId() {
    int maxId = 0;
    for (final item in _dummySaved) {
      final id = item['id_saved_jobs'];
      if (id is int && id > maxId) {
        maxId = id;
      }
    }
    return maxId + 1;
  }

  Future<List<Map<String, dynamic>>> getSavedJobsByIDPelamar(
      int idPelamar) async {
    if (SupabaseService.instance.isInitialized) {
      final online = await NetworkService.instance.isOnline();
      if (online) {
        try {
          final rows = await SupabaseService.instance.client
              .from('saved_jobs')
              .select(
                  '*, post_pekerjaan(*, perusahaan(nama, nama_perusahaan, profile_pict))')
              .eq('id_pelamar', idPelamar)
              .order('id_saved_jobs', ascending: false);

          final mapped = rows
              .map((r) =>
                  _mapSupabaseSavedRow(Map<String, dynamic>.from(r as Map)))
              .toList();

          await LocalDatabaseService.instance
              .saveSavedJobsForPelamar(idPelamar, mapped);
          return mapped;
        } catch (_) {
          // Jatuh ke cache SQLite jika request jaringan gagal
        }
      }

      try {
        return await LocalDatabaseService.instance
            .getCachedSavedJobsByPelamar(idPelamar);
      } catch (_) {
        return [];
      }
    }

    // Mode fallback lokal / unit test
    if (!await NetworkService.instance.isOnline()) {
      try {
        final cached = await LocalDatabaseService.instance
            .getCachedSavedJobsByPelamar(idPelamar);
        if (cached.isNotEmpty) return cached;
      } catch (_) {}
    }

    final enriched = _enrichLocalSaved(idPelamar);
    try {
      await LocalDatabaseService.instance
          .saveSavedJobsForPelamar(idPelamar, enriched);
    } catch (_) {}
    return enriched;
  }

  Future<Map<String, dynamic>> savedJobs(
    int idPostPekerjaan,
    int idPelamar,
  ) async {
    if (SupabaseService.instance.isInitialized) {
      if (!await NetworkService.instance.isOnline()) {
        return {
          "success": false,
          "saved": false,
          "message":
              "Anda sedang offline. Hubungkan internet untuk mengubah simpanan.",
        };
      }

      try {
        final client = SupabaseService.instance.client;
        final existing = await client
            .from('saved_jobs')
            .select('id_saved_jobs')
            .eq('id_pelamar', idPelamar)
            .eq('id_post_pekerjaan', idPostPekerjaan)
            .limit(1);

        if (existing.isEmpty) {
          await client.from('saved_jobs').insert({
            'id_pelamar': idPelamar,
            'id_post_pekerjaan': idPostPekerjaan,
          });
          await getSavedJobsByIDPelamar(idPelamar);
          return {
            "success": true,
            "saved": true,
            "message": "Pekerjaan disimpan",
          };
        } else {
          await client
              .from('saved_jobs')
              .delete()
              .eq('id_pelamar', idPelamar)
              .eq('id_post_pekerjaan', idPostPekerjaan);
          await getSavedJobsByIDPelamar(idPelamar);
          return {
            "success": true,
            "saved": false,
            "message": "Pekerjaan dihapus dari simpanan",
          };
        }
      } catch (_) {
        return {
          "success": false,
          "saved": false,
          "message": "Gagal memperbarui simpanan lowongan.",
        };
      }
    }

    // Mode fallback lokal / unit test
    if (!await NetworkService.instance.isOnline()) {
      return {
        "success": false,
        "saved": false,
        "message":
            "Anda sedang offline. Hubungkan internet untuk mengubah simpanan.",
      };
    }

    final exists = _dummySaved.any((s) =>
        s['id_pelamar'] == idPelamar &&
        s['id_post_pekerjaan'] == idPostPekerjaan);
    if (!exists) {
      final matched = dummyPostPekerjaan.firstWhere(
        (j) => j['id_post_pekerjaan'] == idPostPekerjaan,
        orElse: () => <String, dynamic>{},
      );

      _dummySaved.add({
        'id_saved_jobs': _nextSavedId(),
        'id_pelamar': idPelamar,
        'id_post_pekerjaan': idPostPekerjaan,
        'posisi': matched['posisi'] ?? 'Lowongan Pekerjaan Industri',
        'lokasi': matched['lokasi'] ?? 'Kawasan Industri',
        'job_details':
            matched['job_details'] ?? 'Deskripsi lowongan industri manufaktur.',
        'requirements': matched['requirements'] ?? 'Pengalaman relevan.',
        'status': matched['status'] ?? 'tersedia',
        'createdAt': DateTime.now().toIso8601String(),
      });

      final updated = _enrichLocalSaved(idPelamar);
      try {
        await LocalDatabaseService.instance
            .saveSavedJobsForPelamar(idPelamar, updated);
      } catch (_) {}

      return {
        "success": true,
        "saved": true,
        "message": "Pekerjaan disimpan",
      };
    } else {
      _dummySaved.removeWhere((s) =>
          s['id_pelamar'] == idPelamar &&
          s['id_post_pekerjaan'] == idPostPekerjaan);

      final updated = _enrichLocalSaved(idPelamar);
      try {
        await LocalDatabaseService.instance
            .saveSavedJobsForPelamar(idPelamar, updated);
      } catch (_) {}

      return {
        "success": true,
        "saved": false,
        "message": "Pekerjaan dihapus dari simpanan",
      };
    }
  }

  Future<bool> toggleSavedJobs(
    int idPelamar,
    int idPostPekerjaan,
  ) async {
    final res = await savedJobs(idPostPekerjaan, idPelamar);
    return res['success'] == true;
  }
}
