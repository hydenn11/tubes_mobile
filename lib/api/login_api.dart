import 'package:shared_preferences/shared_preferences.dart';
import 'package:rekanpabrik/dummy/dummy_account.dart';

class LoginAPI {
  final String apiUrl = 'dummy_mode';

  static const List<String> _sessionKeys = [
    'auth_token',
    'user_id',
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
    await Future.delayed(const Duration(milliseconds: 250));

    final cleanInput = email.trim().toLowerCase();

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
        (email.contains('@') ? email.trim() : '$cleanInput@gmail.com');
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

    return {
      'status': true,
      'token': 'dummy_token_12345',
      'message': 'Login berhasil (Mode Frontend)',
    };
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  Future<bool> logout() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in _sessionKeys) {
      await prefs.remove(key);
    }
    return true;
  }
}
