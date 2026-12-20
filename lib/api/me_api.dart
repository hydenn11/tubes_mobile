import 'package:shared_preferences/shared_preferences.dart';
import 'package:rekanpabrik/services/local_db_service.dart';
import 'package:rekanpabrik/services/network_service.dart';
import 'package:rekanpabrik/services/supabase_service.dart';

class meAPI {
  final String apiUrl = 'hybrid_supabase';

  Future<Map<String, dynamic>> getUserProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final role = prefs.getString('user_role') ?? 'pelamar';
    final int userId = prefs.getInt('user_id') ?? 1;

    if (SupabaseService.instance.isInitialized) {
      final online = await NetworkService.instance.isOnline();
      if (online) {
        try {
          final liveProfile =
              await _fetchAndCacheSupabaseProfile(prefs, role, userId);
          if (liveProfile != null) {
            return {
              'status': true,
              'source': 'online',
              'data': liveProfile,
            };
          }
        } catch (_) {
          // Jika jaringan terputus di tengah request, otomatis jatuh ke cache SQLite
        }
      }

      try {
        final cached =
            await LocalDatabaseService.instance.getCachedUserProfile();
        if (cached != null) {
          final cachedRole = (cached['role'] ?? '').toString();
          final expectedRole =
              (role == 'perusahaan' || role == 'hrd') ? 'perusahaan' : 'pelamar';
          final cachedId = cached['id_perusahaan'] ?? cached['id_pelamar'];
          if (cachedRole == expectedRole && cachedId == userId) {
            return {
              'status': true,
              'source': 'offline_cache',
              'data': cached,
            };
          }
        }
      } catch (_) {}
    } else {
      // Pada mode lokal/pengujian: jika sedang disimulasikan offline, utamakan SQLite cache
      final online = await NetworkService.instance.isOnline();
      if (!online) {
        try {
          final cached =
              await LocalDatabaseService.instance.getCachedUserProfile();
          if (cached != null) {
            return {
              'status': true,
              'source': 'offline_cache',
              'data': cached,
            };
          }
        } catch (_) {}
      }
    }

    final fallbackData = await _buildFromSharedPrefs(prefs, role, userId);
    try {
      await LocalDatabaseService.instance.saveUserProfile(fallbackData);
    } catch (_) {}

    return {
      'status': true,
      'data': fallbackData,
    };
  }

  Future<Map<String, dynamic>?> _fetchAndCacheSupabaseProfile(
    SharedPreferences prefs,
    String role,
    int userId,
  ) async {
    final client = SupabaseService.instance.client;

    if (role == 'perusahaan' || role == 'hrd') {
      final rows = await client
          .from('perusahaan')
          .select()
          .eq('id_perusahaan', userId)
          .limit(1);
      if (rows.isEmpty) return null;

      final row = Map<String, dynamic>.from(rows.first as Map);
      final String namaPerusahaan =
          (row['nama_perusahaan'] ?? row['nama'] ?? 'Perusahaan')
              .toString()
              .trim();
      final String email = prefs.getString('user_email') ??
          (row['email_kontak'] ?? 'hrd@rekanpabrik.com').toString();
      final String username = prefs.getString('user_username') ?? 'hrd';
      final String alamat =
          (row['alamat'] ?? 'Kawasan Industri, Indonesia').toString();
      final String about = (row['about'] ??
              'Perusahaan industri manufaktur mitra RekanPabrik.')
          .toString();
      final String companyLogo =
          (row['profile_pict'] ?? 'assets/img/logoRekanPabrik.png').toString();

      await prefs.setString('user_name', namaPerusahaan);
      await prefs.setString('user_nama_perusahaan', namaPerusahaan);
      await prefs.setString('user_email', email);
      await prefs.setString('user_alamat', alamat);
      await prefs.setString('user_about', about);
      await prefs.setString('user_profile_pict', companyLogo);

      final profileData = <String, dynamic>{
        'id': userId,
        'id_perusahaan': userId,
        'role': 'perusahaan',
        'nama': namaPerusahaan,
        'namaPerusahaanAsli': namaPerusahaan,
        'nama_perusahaan': namaPerusahaan,
        'username': username,
        'email': email,
        'alamat': alamat,
        'deskripsi': about,
        'about': about,
        'aboutMe': about,
        'about_me': about,
        'profile_pict': companyLogo,
        'img': companyLogo,
      };

      await LocalDatabaseService.instance.saveUserProfile(profileData);
      return profileData;
    } else {
      final rows = await client
          .from('pelamar')
          .select()
          .eq('id_pelamar', userId)
          .limit(1);
      if (rows.isEmpty) return null;

      final row = Map<String, dynamic>.from(rows.first as Map);
      final String firstName =
          (row['first_name'] ?? 'Pelamar').toString().trim();
      final String lastName = (row['last_name'] ?? '').toString().trim();
      final String fullName =
          lastName.isNotEmpty ? '$firstName $lastName' : firstName;
      final String email = (row['email'] ?? '').toString().trim();
      final String username =
          (row['username'] ?? firstName.toLowerCase()).toString().trim();
      final String alamat = (row['alamat'] ?? 'Indonesia').toString();
      final String about =
          (row['about'] ?? 'Pencari kerja industri manufaktur & pabrik.')
              .toString();
      final String? phone = row['phone']?.toString();
      final String profilePict =
          (row['profile_pict'] ?? 'assets/img/defaultPict.png').toString();
      final String? cvFileName = row['cv_file_name']?.toString();
      final String? cvUrl = row['cv_url']?.toString();

      await prefs.setString('user_name', fullName);
      await prefs.setString('user_first_name', firstName);
      await prefs.setString('user_last_name', lastName);
      await prefs.setString('user_email', email);
      await prefs.setString('user_username', username);
      await prefs.setString('user_alamat', alamat);
      await prefs.setString('user_about', about);
      if (phone != null && phone.isNotEmpty) {
        await prefs.setString('user_phone', phone);
      }
      await prefs.setString('user_profile_pict', profilePict);
      if (cvFileName != null && cvFileName.isNotEmpty) {
        await prefs.setString('user_cv', cvFileName);
      } else {
        await prefs.remove('user_cv');
      }
      if (cvUrl != null && cvUrl.isNotEmpty) {
        await prefs.setString('user_curriculum_vitae', cvUrl);
      } else {
        await prefs.remove('user_curriculum_vitae');
      }

      final profileData = <String, dynamic>{
        'id': userId,
        'id_pelamar': userId,
        'role': 'pelamar',
        'nama': fullName,
        'first_name': firstName,
        'last_name': lastName,
        'username': username,
        'email': email,
        'alamat': alamat,
        'phone': phone,
        'about': about,
        'aboutMe': about,
        'about_me': about,
        'profile_pict': profilePict,
        'img': profilePict,
        'curriculum_vitae': cvUrl ?? cvFileName,
        'cv_path': cvUrl ?? cvFileName,
        'cv': cvFileName ?? cvUrl,
      };

      await LocalDatabaseService.instance.saveUserProfile(profileData);
      return profileData;
    }
  }

  Future<Map<String, dynamic>> _buildFromSharedPrefs(
    SharedPreferences prefs,
    String role,
    int userId,
  ) async {
    String? storedName = prefs.getString('user_name');
    String? storedCompany = prefs.getString('user_nama_perusahaan');
    if (storedName == 'PT Sentosa Makmur' ||
        storedCompany == 'PT Sentosa Makmur') {
      storedName = 'PT Astra Otoparts Tbk';
      storedCompany = 'PT Astra Otoparts Tbk';
      await prefs.setString('user_name', storedName);
      await prefs.setString('user_nama_perusahaan', storedCompany);
      await prefs.setString(
          'user_alamat', 'Kawasan Industri GIIC Cikarang, Jawa Barat');
    }

    final email = prefs.getString('user_email') ??
        (role == 'perusahaan' ? 'hrd@astra-otoparts.com' : 'rafif@gmail.com');
    final name = storedName ??
        (role == 'perusahaan' ? 'PT Astra Otoparts Tbk' : 'Rafif Purnomo');
    final nameParts =
        name.trim().isNotEmpty ? name.trim().split(RegExp(r'\s+')) : ['Rafif'];
    final firstName = prefs.getString('user_first_name') ?? nameParts.first;
    final lastName = prefs.getString('user_last_name') ??
        (nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '');
    final username =
        prefs.getString('user_username') ?? firstName.toLowerCase();
    final namaPerusahaan =
        storedCompany ?? (prefs.getString('user_nama_perusahaan') ?? name);

    final cvPath = prefs.getString('user_curriculum_vitae');
    final cvName =
        prefs.getString('user_cv') ?? cvPath?.split(RegExp(r'[\\/]')).last;
    final phone = prefs.getString('user_phone');

    if (role == 'perusahaan' || role == 'hrd') {
      final alamat = prefs.getString('user_alamat') ??
          'Kawasan Industri GIIC Cikarang, Jawa Barat';
      final about = prefs.getString('user_about') ??
          'Perusahaan manufaktur terkemuka di Indonesia yang memproduksi berbagai komponen suku cadang otomotif presisi tinggi.';
      final companyLogo = prefs.getString('user_profile_pict') ??
          'assets/img/logoRekanPabrik.png';

      return {
        'id': userId,
        'id_perusahaan': userId,
        'role': 'perusahaan',
        'nama': namaPerusahaan,
        'namaPerusahaanAsli': namaPerusahaan,
        'nama_perusahaan': namaPerusahaan,
        'username': username,
        'email': email,
        'alamat': alamat,
        'deskripsi': about,
        'about': about,
        'aboutMe': about,
        'about_me': about,
        'profile_pict': companyLogo,
        'img': companyLogo,
      };
    } else {
      final alamat = prefs.getString('user_alamat') ??
          'Jl. Industri Manufaktur No. 10, Cikarang';
      final aboutPelamar = prefs.getString('user_about') ??
          'Operator produksi berpengalaman dengan sertifikasi K3.';
      final profilePict =
          prefs.getString('user_profile_pict') ?? 'assets/img/defaultPict.png';

      return {
        'id': userId,
        'id_pelamar': userId,
        'role': 'pelamar',
        'nama': name,
        'first_name': firstName,
        'last_name': lastName,
        'username': username,
        'email': email,
        'alamat': alamat,
        'phone': phone,
        'about': aboutPelamar,
        'aboutMe': aboutPelamar,
        'about_me': aboutPelamar,
        'profile_pict': profilePict,
        'img': profilePict,
        'curriculum_vitae': cvPath ?? cvName,
        'cv_path': cvPath ?? cvName,
        'cv': cvName ?? cvPath,
      };
    }
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }
}
