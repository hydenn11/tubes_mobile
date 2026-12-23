import 'package:shared_preferences/shared_preferences.dart';
import 'package:rekanpabrik/api/posting_pekerjaan_api.dart';
import 'package:rekanpabrik/dummy/dummy_account.dart';
import 'package:rekanpabrik/dummy/dummy_perusahaan.dart';
import 'package:rekanpabrik/dummy/dummy_postingan_pekerjaan.dart';
import 'package:rekanpabrik/services/local_db_service.dart';
import 'package:rekanpabrik/services/network_service.dart';
import 'package:rekanpabrik/services/supabase_service.dart';

class MelamarPekerjaanapi {
  final String apiUrl = 'hybrid_supabase';

  static const String lamaranSelectQuery =
      '*, pelamar(*), post_pekerjaan(*, perusahaan(id_perusahaan, nama, nama_perusahaan, profile_pict))';

  static Map<String, dynamic> mapSupabaseLamaranRow(Map<String, dynamic> row) {
    final int idLamaran = (row['id_lamaran_pekerjaan'] as num).toInt();
    final int idPelamar = (row['id_pelamar'] as num?)?.toInt() ?? 0;
    final int idPost = (row['id_post_pekerjaan'] as num?)?.toInt() ?? 0;

    final Map<String, dynamic> pelamar = row['pelamar'] is Map
        ? Map<String, dynamic>.from(row['pelamar'] as Map)
        : <String, dynamic>{};
    final Map<String, dynamic> post = row['post_pekerjaan'] is Map
        ? Map<String, dynamic>.from(row['post_pekerjaan'] as Map)
        : <String, dynamic>{};
    final Map<String, dynamic> company = post['perusahaan'] is Map
        ? Map<String, dynamic>.from(post['perusahaan'] as Map)
        : <String, dynamic>{};

    final int idPerusahaan = (post['id_perusahaan'] as num?)?.toInt() ??
        (company['id_perusahaan'] as num?)?.toInt() ??
        (row['id_perusahaan'] as num?)?.toInt() ??
        1;
    final String namaPerusahaan = (company['nama_perusahaan'] ??
            company['nama'] ??
            row['nama_perusahaan'] ??
            'PT Manufaktur Industri')
        .toString()
        .trim();
    final String posisi = (post['posisi'] ??
            row['posisi'] ??
            row['posisi_dilamar'] ??
            'Operator Produksi')
        .toString()
        .trim();
    final String lokasi =
        (post['lokasi'] ?? row['lokasi'] ?? 'Kawasan Industri').toString();
    final String statusLamaran =
        (row['status_lamaran'] ?? row['status'] ?? 'diproses').toString();
    final String firstName =
        (pelamar['first_name'] ?? row['first_name'] ?? 'Pelamar').toString();
    final String lastName =
        (pelamar['last_name'] ?? row['last_name'] ?? '').toString();
    final String email =
        (pelamar['email'] ?? row['email'] ?? 'pelamar@rekanpabrik.com')
            .toString();
    final String profilePict = (pelamar['profile_pict'] ??
            row['profile_pict'] ??
            'assets/img/defaultPict.png')
        .toString();
    final String linkCv = (row['link_cv'] ??
            pelamar['cv_url'] ??
            pelamar['cv_file_name'] ??
            '')
        .toString();
    final String aboutMe = (pelamar['about'] ??
            row['about_me'] ??
            'Pencari kerja industri manufaktur & pabrik.')
        .toString();
    final String phone =
        (pelamar['phone'] ?? row['nomor_telpon'] ?? '081234567890').toString();
    final String alamat =
        (pelamar['alamat'] ?? row['alamat'] ?? 'Indonesia').toString();
    final String createdAtStr = (row['created_at'] ??
            row['createdAt'] ??
            DateTime.now().toIso8601String())
        .toString();

    return {
      'id_lamaran_pekerjaan': idLamaran,
      'id_pelamar': idPelamar,
      'id_post_pekerjaan': idPost,
      'id_perusahaan': idPerusahaan,
      'nama_perusahaan': namaPerusahaan,
      'posisi': posisi,
      'posisi_dilamar': posisi,
      'lokasi': lokasi,
      'status_lamaran': statusLamaran,
      'status': statusLamaran,
      'createdAt': createdAtStr,
      'first_name': firstName,
      'last_name': lastName,
      'email': email,
      'profile_pict': profilePict,
      'link_cv': linkCv,
      'curriculum_vitae': linkCv,
      'about_me': aboutMe,
      'nomor_telpon': phone,
      'alamat': alamat,
    };
  }

  Map<String, dynamic> _normalizeDummyLamaran(Map<String, dynamic> raw) {
    final copy = Map<String, dynamic>.from(raw);
    if (copy['id_perusahaan'] == null) {
      final int postId = (copy['id_post_pekerjaan'] ?? 0) as int;
      final matchedJob = dummyPostPekerjaan.firstWhere(
        (j) => j['id_post_pekerjaan'] == postId,
        orElse: () => <String, dynamic>{},
      );
      copy['id_perusahaan'] = matchedJob['id_perusahaan'] ?? 1;
    }
    final statusVal = copy['status_lamaran'] ?? copy['status'] ?? 'diproses';
    copy['status_lamaran'] = statusVal;
    copy['status'] = statusVal;
    copy['posisi'] = copy['posisi'] ?? copy['posisi_dilamar'] ?? 'Operator Produksi';
    copy['posisi_dilamar'] = copy['posisi_dilamar'] ?? copy['posisi'];
    return copy;
  }

  Future<List<Map<String, dynamic>>> gethistoryLamaran(int idPelamar) async {
    if (SupabaseService.instance.isInitialized) {
      final online = await NetworkService.instance.isOnline();
      if (online) {
        try {
          final rows = await SupabaseService.instance.client
              .from('lamaran_pekerjaan')
              .select(lamaranSelectQuery)
              .eq('id_pelamar', idPelamar)
              .order('id_lamaran_pekerjaan', ascending: false);

          final mapped = rows
              .map((r) => mapSupabaseLamaranRow(Map<String, dynamic>.from(r as Map)))
              .toList();

          await LocalDatabaseService.instance
              .saveLamaranForPelamar(idPelamar, mapped);
          return mapped;
        } catch (_) {
          // Jatuh ke cache SQLite jika request jaringan gagal
        }
      }

      try {
        return await LocalDatabaseService.instance
            .getCachedLamaranByPelamar(idPelamar);
      } catch (_) {
        return [];
      }
    }

    // Mode fallback lokal / unit test
    if (!await NetworkService.instance.isOnline()) {
      try {
        final cached = await LocalDatabaseService.instance
            .getCachedLamaranByPelamar(idPelamar);
        if (cached.isNotEmpty) return cached;
      } catch (_) {}
    }

    final list = Postingpekerjaanapi.dummyPelamar
        .where((item) => item['id_pelamar'] == idPelamar)
        .map(_normalizeDummyLamaran)
        .toList();
    try {
      await LocalDatabaseService.instance
          .saveLamaranForPelamar(idPelamar, list);
    } catch (_) {}
    return list;
  }

  Future<Map<String, dynamic>> lamarPekerjaan(
      int idPostPekerjaan, int idPelamar) async {
    if (!await NetworkService.instance.isOnline()) {
      return {
        "success": false,
        "message":
            "Anda sedang offline. Hubungkan internet untuk mengirim lamaran.",
      };
    }

    if (SupabaseService.instance.isInitialized) {
      try {
        final client = SupabaseService.instance.client;

        final dupRows = await client
            .from('lamaran_pekerjaan')
            .select('id_lamaran_pekerjaan')
            .eq('id_pelamar', idPelamar)
            .eq('id_post_pekerjaan', idPostPekerjaan)
            .limit(1);

        if (dupRows.isNotEmpty) {
          return {
            "success": false,
            "message": "Anda sudah mengajukan lamaran untuk lowongan ini.",
          };
        }

        final jobRows = await client
            .from('post_pekerjaan')
            .select('*, perusahaan(nama, nama_perusahaan)')
            .eq('id_post_pekerjaan', idPostPekerjaan)
            .limit(1);

        if (jobRows.isEmpty) {
          return {
            "success": false,
            "message": "Data lowongan pekerjaan tidak ditemukan.",
          };
        }

        final job = Map<String, dynamic>.from(jobRows.first as Map);
        final jobStatus =
            (job['status'] ?? 'tersedia').toString().toLowerCase();
        if (jobStatus == 'ditutup') {
          return {
            "success": false,
            "message": "Maaf, lowongan pekerjaan ini sudah ditutup.",
          };
        }

        final prefs = await SharedPreferences.getInstance();
        String cvLink = prefs.getString('user_curriculum_vitae') ??
            prefs.getString('user_cv') ??
            '';

        if (cvLink.isEmpty) {
          final pelamarRows = await client
              .from('pelamar')
              .select('cv_url, cv_file_name')
              .eq('id_pelamar', idPelamar)
              .limit(1);
          if (pelamarRows.isNotEmpty) {
            final p = Map<String, dynamic>.from(pelamarRows.first as Map);
            cvLink =
                (p['cv_url'] ?? p['cv_file_name'] ?? '').toString();
          }
        }

        final inserted = await client
            .from('lamaran_pekerjaan')
            .insert({
              'id_pelamar': idPelamar,
              'id_post_pekerjaan': idPostPekerjaan,
              'status_lamaran': 'diproses',
              'link_cv': cvLink,
            })
            .select(lamaranSelectQuery)
            .single();

        final mapped =
            mapSupabaseLamaranRow(Map<String, dynamic>.from(inserted));
        await LocalDatabaseService.instance.upsertLamaran(mapped);

        return {
          "success": true,
          "message":
              "Lamaran ke ${mapped['nama_perusahaan']} berhasil dikirim!",
        };
      } catch (_) {
        return {
          "success": false,
          "message": "Gagal mengirim lamaran ke server. Silakan coba lagi.",
        };
      }
    }

    // Mode fallback lokal / unit test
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

    final newEntry = <String, dynamic>{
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
    };

    Postingpekerjaanapi.dummyPelamar.insert(0, newEntry);
    try {
      await LocalDatabaseService.instance.upsertLamaran(newEntry);
    } catch (_) {}

    return {
      "success": true,
      "message": "Lamaran ke $namaPerusahaan berhasil dikirim!",
    };
  }

  Future<Map<String, dynamic>> getDetailPostinganByIdPostingan(
      int idPostingan) async {
    if (SupabaseService.instance.isInitialized) {
      final online = await NetworkService.instance.isOnline();
      if (online) {
        try {
          final rows = await SupabaseService.instance.client
              .from('lamaran_pekerjaan')
              .select(lamaranSelectQuery)
              .eq('id_lamaran_pekerjaan', idPostingan)
              .limit(1);

          if (rows.isEmpty) return {};
          final mapped = mapSupabaseLamaranRow(
            Map<String, dynamic>.from(rows.first as Map),
          );
          await LocalDatabaseService.instance.upsertLamaran(mapped);
          return mapped;
        } catch (_) {
          // Jatuh ke cache SQLite jika request jaringan gagal
        }
      }

      try {
        final cached = await LocalDatabaseService.instance
            .getCachedLamaranById(idPostingan);
        return cached ?? {};
      } catch (_) {
        return {};
      }
    }

    // Mode fallback lokal / unit test
    if (!await NetworkService.instance.isOnline()) {
      try {
        final cached = await LocalDatabaseService.instance
            .getCachedLamaranById(idPostingan);
        if (cached != null) return cached;
      } catch (_) {}
    }

    final history = Postingpekerjaanapi.dummyPelamar.firstWhere(
      (element) => element['id_lamaran_pekerjaan'] == idPostingan,
      orElse: () => <String, dynamic>{},
    );

    if (history.isEmpty) {
      return {};
    }

    final normalized = _normalizeDummyLamaran(history);
    try {
      await LocalDatabaseService.instance.upsertLamaran(normalized);
    } catch (_) {}
    return normalized;
  }

  Future<bool> ubahStatusPelamar(
    String status,
    int idLamaranPekerjaan,
  ) async {
    if (!await NetworkService.instance.isOnline()) {
      return false;
    }

    if (SupabaseService.instance.isInitialized) {
      try {
        final updatedRows = await SupabaseService.instance.client
            .from('lamaran_pekerjaan')
            .update({'status_lamaran': status})
            .eq('id_lamaran_pekerjaan', idLamaranPekerjaan)
            .select(lamaranSelectQuery);

        if (updatedRows.isEmpty) return false;
        final mapped = mapSupabaseLamaranRow(
          Map<String, dynamic>.from(updatedRows.first as Map),
        );
        await LocalDatabaseService.instance.upsertLamaran(mapped);
        return true;
      } catch (_) {
        return false;
      }
    }

    final pIndex = Postingpekerjaanapi.dummyPelamar.indexWhere(
        (element) => element['id_lamaran_pekerjaan'] == idLamaranPekerjaan);
    if (pIndex != -1) {
      Postingpekerjaanapi.dummyPelamar[pIndex]['status_lamaran'] = status;
      Postingpekerjaanapi.dummyPelamar[pIndex]['status'] = status;
      final normalized =
          _normalizeDummyLamaran(Postingpekerjaanapi.dummyPelamar[pIndex]);
      try {
        await LocalDatabaseService.instance.upsertLamaran(normalized);
      } catch (_) {}
      return true;
    }
    return false;
  }
}
