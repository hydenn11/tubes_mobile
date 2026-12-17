import 'package:shared_preferences/shared_preferences.dart';

class meAPI {
  final String apiUrl = 'dummy_mode';

  Future<Map<String, dynamic>> getUserProfile() async {
    await Future.delayed(const Duration(milliseconds: 120));
    final prefs = await SharedPreferences.getInstance();
    final role = prefs.getString('user_role') ?? 'pelamar';
    final int userId = prefs.getInt('user_id') ?? 1;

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
        'status': true,
        'data': {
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
        }
      };
    } else {
      final alamat = prefs.getString('user_alamat') ??
          'Jl. Industri Manufaktur No. 10, Cikarang';
      final aboutPelamar = prefs.getString('user_about') ??
          'Operator produksi berpengalaman dengan sertifikasi K3.';
      final profilePict =
          prefs.getString('user_profile_pict') ?? 'assets/img/defaultPict.png';

      return {
        'status': true,
        'data': {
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
        }
      };
    }
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }
}
