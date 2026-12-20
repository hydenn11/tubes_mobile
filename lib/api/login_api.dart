import 'package:shared_preferences/shared_preferences.dart';
import 'package:rekanpabrik/dummy/dummy_account.dart';
import 'package:rekanpabrik/services/local_db_service.dart';
import 'package:rekanpabrik/services/network_service.dart';
import 'package:rekanpabrik/services/supabase_service.dart';

class LoginAPI {
  final String apiUrl = 'hybrid_supabase';

  static const List<String> _sessionKeys = [
    'auth_token',
    'user_id',
    'user_id_akun_hrd',
    'user_role',
    'user_email',
    'user_name',
    'user_first_name',
    'user_last_name',
    'user_username',
    'user_nama_perusahaan',
    'user_alamat',
    'user_about',
    'user_phone',
    'user_profile_pict',
    'user_cv',
    'user_curriculum_vitae',
  ];

  Future<Map<String, dynamic>> login(
    String email,
    String password,
  ) async {
    final cleanInput = email.trim().toLowerCase();
    if (cleanInput.isEmpty || password.isEmpty) {
      return {
        'status': false,
        'message': 'Email/Username dan kata sandi wajib diisi',
      };
    }

    if (SupabaseService.instance.isInitialized) {
      return _loginWithSupabase(cleanInput, password);
    }

    return _loginWithLocalFallback(email, cleanInput, password);
  }

  Future<Map<String, dynamic>> _loginWithSupabase(
    String cleanInput,
    String password,
  ) async {
    final online = await NetworkService.instance.isOnline();
    if (!online) {
      return {
        'status': false,
        'message':
            'Tidak ada koneksi internet. Hubungkan jaringan untuk masuk ke akun.',
      };
    }

    try {
      final client = SupabaseService.instance.client;
      final passwordHash = SupabaseService.hashPassword(password);
      final bool isEmailInput = cleanInput.contains('@');

      // 1. Cek tabel pelamar
      List<dynamic> pelamarRows = await client
          .from('pelamar')
          .select()
          .ilike(isEmailInput ? 'email' : 'username', cleanInput)
          .limit(1);

      if (pelamarRows.isEmpty && !isEmailInput) {
        pelamarRows = await client
            .from('pelamar')
            .select()
            .ilike('email', cleanInput)
            .limit(1);
      }

      if (pelamarRows.isNotEmpty) {
        final row = Map<String, dynamic>.from(pelamarRows.first as Map);
        if (row['password_hash'] == passwordHash) {
          await _persistPelamarSession(row);
          return {
            'status': true,
            'token': 'supabase_session_pelamar_${row['id_pelamar']}',
            'message': 'Login berhasil',
          };
        }
      }

      // 2. Cek tabel akun_hrd beserta relasi perusahaan
      List<dynamic> hrdRows = await client
          .from('akun_hrd')
          .select('*, perusahaan(*)')
          .ilike(isEmailInput ? 'email' : 'username', cleanInput)
          .limit(1);

      if (hrdRows.isEmpty && !isEmailInput) {
        hrdRows = await client
            .from('akun_hrd')
            .select('*, perusahaan(*)')
            .ilike('email', cleanInput)
            .limit(1);
      }

      if (hrdRows.isNotEmpty) {
        final row = Map<String, dynamic>.from(hrdRows.first as Map);
        if (row['password_hash'] == passwordHash) {
          await _persistHrdSession(row);
          return {
            'status': true,
            'token': 'supabase_session_hrd_${row['id_perusahaan']}',
            'message': 'Login berhasil',
          };
        }
      }

      return {
        'status': false,
        'message': 'Email/Username atau kata sandi tidak sesuai',
      };
    } catch (e) {
      return {
        'status': false,
        'message': 'Gagal terhubung ke server. Periksa koneksi internet Anda.',
      };
    }
  }

  Future<void> _persistPelamarSession(Map<String, dynamic> row) async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in _sessionKeys) {
      await prefs.remove(key);
    }

    final int idPelamar = (row['id_pelamar'] as num).toInt();
    final String firstName = (row['first_name'] ?? 'Pelamar').toString().trim();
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

    await prefs.setString('auth_token', 'supabase_pelamar_$idPelamar');
    await prefs.setInt('user_id', idPelamar);
    await prefs.setString('user_role', 'pelamar');
    await prefs.setString('user_email', email);
    await prefs.setString('user_name', fullName);
    await prefs.setString('user_first_name', firstName);
    await prefs.setString('user_last_name', lastName);
    await prefs.setString('user_username', username);
    await prefs.setString('user_alamat', alamat);
    await prefs.setString('user_about', about);
    if (phone != null && phone.isNotEmpty) {
      await prefs.setString('user_phone', phone);
    }
    if (profilePict.isNotEmpty) {
      await prefs.setString('user_profile_pict', profilePict);
    }
    if (cvFileName != null && cvFileName.isNotEmpty) {
      await prefs.setString('user_cv', cvFileName);
    }
    if (cvUrl != null && cvUrl.isNotEmpty) {
      await prefs.setString('user_curriculum_vitae', cvUrl);
    }

    await LocalDatabaseService.instance.saveUserProfile({
      'id': idPelamar,
      'id_pelamar': idPelamar,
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
    });
  }

  Future<void> _persistHrdSession(Map<String, dynamic> hrdRow) async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in _sessionKeys) {
      await prefs.remove(key);
    }

    final int idAkunHrd = (hrdRow['id_akun_hrd'] as num).toInt();
    final int idPerusahaan = (hrdRow['id_perusahaan'] as num).toInt();
    final Map<String, dynamic> company = hrdRow['perusahaan'] is Map
        ? Map<String, dynamic>.from(hrdRow['perusahaan'] as Map)
        : <String, dynamic>{};

    final String namaPerusahaan =
        (company['nama_perusahaan'] ?? company['nama'] ?? 'Perusahaan')
            .toString()
            .trim();
    final String email = (hrdRow['email'] ?? '').toString().trim();
    final String username = (hrdRow['username'] ?? 'hrd').toString().trim();
    final String alamat =
        (company['alamat'] ?? 'Kawasan Industri, Indonesia').toString();
    final String about = (company['about'] ??
            'Perusahaan industri manufaktur mitra RekanPabrik.')
        .toString();
    final String companyLogo =
        (company['profile_pict'] ?? 'assets/img/logoRekanPabrik.png')
            .toString();

    await prefs.setString('auth_token', 'supabase_hrd_$idPerusahaan');
    await prefs.setInt('user_id', idPerusahaan);
    await prefs.setInt('user_id_akun_hrd', idAkunHrd);
    await prefs.setString('user_role', 'perusahaan');
    await prefs.setString('user_email', email);
    await prefs.setString('user_name', namaPerusahaan);
    await prefs.setString('user_first_name', namaPerusahaan);
    await prefs.setString('user_last_name', '');
    await prefs.setString('user_username', username);
    await prefs.setString('user_nama_perusahaan', namaPerusahaan);
    await prefs.setString('user_alamat', alamat);
    await prefs.setString('user_about', about);
    await prefs.setString('user_profile_pict', companyLogo);

    await LocalDatabaseService.instance.saveUserProfile({
      'id': idPerusahaan,
      'id_perusahaan': idPerusahaan,
      'id_akun_hrd': idAkunHrd,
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
    });
  }

  Future<Map<String, dynamic>> _loginWithLocalFallback(
    String rawInput,
    String cleanInput,
    String password,
  ) async {
    await Future.delayed(const Duration(milliseconds: 100));

    final match = dummyAccounts.firstWhere(
      (acc) =>
          ((acc['email']?.toString().toLowerCase() == cleanInput) ||
              (acc['username']?.toString().toLowerCase() == cleanInput)) &&
          acc['password'] == password,
      orElse: () => {},
    );

    if (match.isEmpty) {
      return {
        'status': false,
        'message': 'Email/Username atau kata sandi tidak sesuai',
      };
    }

    final rawRole = match['role']?.toString().toLowerCase() ?? 'pelamar';
    final String role =
        (rawRole == 'hrd' || rawRole == 'perusahaan') ? 'perusahaan' : 'pelamar';
    final int userId = role == 'perusahaan'
        ? (match['id_perusahaan'] as int? ?? 1)
        : (match['id_pelamar'] as int? ?? 1);
    final String finalEmail = match['email']?.toString() ??
        (rawInput.contains('@') ? rawInput.trim() : '$cleanInput@gmail.com');
    final String fullName = (match['nama_perusahaan'] ??
            match['name'] ??
            "${match['first_name'] ?? ''} ${match['last_name'] ?? ''}")
        .toString()
        .trim();
    final List<String> nameParts =
        fullName.isNotEmpty ? fullName.split(RegExp(r'\s+')) : ['Pengguna'];
    final String firstName =
        match['first_name']?.toString() ?? nameParts.first;
    final String lastName = match['last_name']?.toString() ??
        (nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '');
    final String username = match['username']?.toString() ?? cleanInput;
    final String? namaPerusahaan = match['nama_perusahaan']?.toString() ??
        (role == 'perusahaan' ? fullName : null);
    final String? alamat = match['alamat']?.toString();
    final String? about = match['about']?.toString();
    final String? phone = match['phone']?.toString();
    final String? profilePict = match['profile_pict']?.toString();
    final String? cv = match['cv']?.toString();
    final String? curriculumVitae = match['curriculum_vitae']?.toString();

    final prefs = await SharedPreferences.getInstance();
    for (final key in _sessionKeys) {
      await prefs.remove(key);
    }

    await prefs.setString('auth_token', 'dummy_token_12345');
    await prefs.setInt('user_id', userId);
    await prefs.setString('user_role', role);
    await prefs.setString('user_email', finalEmail);
    await prefs.setString('user_name', fullName);
    await prefs.setString('user_first_name', firstName);
    await prefs.setString('user_last_name', lastName);
    await prefs.setString('user_username', username);
    if (namaPerusahaan != null) {
      await prefs.setString('user_nama_perusahaan', namaPerusahaan);
    }
    if (alamat != null) {
      await prefs.setString('user_alamat', alamat);
    }
    if (about != null) {
      await prefs.setString('user_about', about);
    }
    if (phone != null) {
      await prefs.setString('user_phone', phone);
    }
    if (profilePict != null && profilePict.isNotEmpty) {
      await prefs.setString('user_profile_pict', profilePict);
    }
    if (cv != null && cv.isNotEmpty) {
      await prefs.setString('user_cv', cv);
    }
    if (curriculumVitae != null && curriculumVitae.isNotEmpty) {
      await prefs.setString('user_curriculum_vitae', curriculumVitae);
    }

    try {
      await LocalDatabaseService.instance.saveUserProfile({
        'id': userId,
        if (role == 'perusahaan')
          'id_perusahaan': userId
        else
          'id_pelamar': userId,
        'role': role,
        'nama': fullName,
        'first_name': firstName,
        'last_name': lastName,
        'nama_perusahaan': namaPerusahaan,
        'namaPerusahaanAsli': namaPerusahaan,
        'username': username,
        'email': finalEmail,
        'alamat': alamat,
        'phone': phone,
        'about': about,
        'aboutMe': about,
        'about_me': about,
        'deskripsi': about,
        'profile_pict': profilePict ??
            (role == 'perusahaan'
                ? 'assets/img/logoRekanPabrik.png'
                : 'assets/img/defaultPict.png'),
        'img': profilePict ??
            (role == 'perusahaan'
                ? 'assets/img/logoRekanPabrik.png'
                : 'assets/img/defaultPict.png'),
        'cv': cv,
        'curriculum_vitae': curriculumVitae ?? cv,
        'cv_path': curriculumVitae ?? cv,
      });
    } catch (_) {}

    return {
      'status': true,
      'token': 'dummy_token_12345',
      'message': 'Login berhasil',
    };
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  Future<String?> getActiveRole() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    if (token == null || token.isEmpty) return null;
    return prefs.getString('user_role') ?? 'pelamar';
  }

  Future<bool> logout() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in _sessionKeys) {
      await prefs.remove(key);
    }
    try {
      await LocalDatabaseService.instance.clearCachedUserProfile();
    } catch (_) {}
    return true;
  }
}
