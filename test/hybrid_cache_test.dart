import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:rekanpabrik/api/login_api.dart';
import 'package:rekanpabrik/api/me_api.dart';
import 'package:rekanpabrik/api/pelamar_api.dart';
import 'package:rekanpabrik/api/perusahaan_api.dart';
import 'package:rekanpabrik/services/local_db_service.dart';
import 'package:rekanpabrik/services/network_service.dart';
import 'package:rekanpabrik/services/supabase_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final localDb = LocalDatabaseService.instance;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await localDb.open(customPath: inMemoryDatabasePath);
  });

  tearDown(() async {
    NetworkService.instance.debugOverrideOnline = null;
    await localDb.close();
  });

  test('SHA-256 password hash sesuai dengan PostgreSQL encode(sha256, hex)',
      () {
    expect(
      SupabaseService.hashPassword('password123'),
      'ef92b778bafe771e89245b89ecbc08a44a4e166c06659911881f383d4473e94f',
    );
  });

  test(
      'Siklus Hybrid Cache: Online simpan V1 -> Offline baca V1 -> Online update V2 -> Offline baca V2',
      () async {
    // 1. Online pertama: simpan data lowongan versi 1 dari server ke SQLite lokal
    NetworkService.instance.debugOverrideOnline = true;
    expect(await NetworkService.instance.isOnline(), isTrue);

    await localDb.saveAllPostPekerjaan([
      {
        'id_post_pekerjaan': 101,
        'id_perusahaan': 1,
        'posisi': 'Operator Produksi Shift 1',
        'lokasi': 'Kawasan GIIC Cikarang',
        'gaji': 'Rp 5.2 - 6.0 Juta',
        'status': 'tersedia',
        'nama_perusahaan': 'PT Astra Otoparts Tbk',
      },
    ]);

    // 2. Jaringan mati (Offline): baca dari SQLite lokal (harus dapat V1)
    NetworkService.instance.debugOverrideOnline = false;
    expect(await NetworkService.instance.isOnline(), isFalse);

    final offlineJobsV1 = await localDb.getCachedAllPostPekerjaan();
    expect(offlineJobsV1.length, 1);
    expect(offlineJobsV1.first['posisi'], 'Operator Produksi Shift 1');
    expect(offlineJobsV1.first['gaji'], 'Rp 5.2 - 6.0 Juta');

    // 3. Jaringan menyala kembali (Online): server punya update gaji & lowongan baru (V2)
    NetworkService.instance.debugOverrideOnline = true;
    expect(await NetworkService.instance.isOnline(), isTrue);

    await localDb.saveAllPostPekerjaan([
      {
        'id_post_pekerjaan': 101,
        'id_perusahaan': 1,
        'posisi': 'Operator Produksi Shift 1',
        'lokasi': 'Kawasan GIIC Cikarang',
        'gaji': 'Rp 5.8 - 6.8 Juta',
        'status': 'tersedia',
        'nama_perusahaan': 'PT Astra Otoparts Tbk',
      },
      {
        'id_post_pekerjaan': 102,
        'id_perusahaan': 2,
        'posisi': 'Teknisi PLC Otomasi',
        'lokasi': 'Kawasan KIIC Karawang',
        'gaji': 'Rp 7.0 - 8.5 Juta',
        'status': 'tersedia',
        'nama_perusahaan': 'PT Toyota Motor Manufacturing Indonesia',
      },
    ]);

    // 4. Jaringan dimatikan lagi (Offline): data offline harus memakai data V2 terbaru
    NetworkService.instance.debugOverrideOnline = false;
    expect(await NetworkService.instance.isOnline(), isFalse);

    final offlineJobsV2 = await localDb.getCachedAllPostPekerjaan();
    expect(offlineJobsV2.length, 2);
    final updatedJob101 = offlineJobsV2
        .firstWhere((j) => j['id_post_pekerjaan'] == 101);
    expect(updatedJob101['gaji'], 'Rp 5.8 - 6.8 Juta');
    expect(await localDb.getLastSyncedAt('post_pekerjaan_all'), isNotNull);
  });

  test('Cache SQLite menyimpan profil, perusahaan, lamaran, dan saved jobs',
      () async {
    await localDb.saveUserProfile({
      'id_pelamar': 2,
      'role': 'pelamar',
      'first_name': 'Luthfi',
      'last_name': 'Ramadhan',
      'email': 'luthfi@gmail.com',
    });

    await localDb.savePerusahaanList([
      {
        'id_perusahaan': 1,
        'nama_perusahaan': 'PT Astra Otoparts Tbk',
        'alamat': 'Cikarang',
      },
    ]);

    await localDb.saveLamaranForPelamar(2, [
      {
        'id_lamaran_pekerjaan': 50,
        'id_pelamar': 2,
        'id_post_pekerjaan': 1,
        'id_perusahaan': 1,
        'posisi': 'Operator Produksi',
        'status_lamaran': 'diproses',
      },
    ]);

    await localDb.saveSavedJobsForPelamar(2, [
      {
        'id_saved_jobs': 10,
        'id_pelamar': 2,
        'id_post_pekerjaan': 1,
        'posisi': 'Operator Produksi',
      },
    ]);

    final profile = await localDb.getCachedUserProfile();
    expect(profile?['first_name'], 'Luthfi');

    final companies = await localDb.getCachedPerusahaanList();
    expect(companies.length, 1);
    expect(companies.first['nama_perusahaan'], 'PT Astra Otoparts Tbk');

    final lamaran = await localDb.getCachedLamaranByPelamar(2);
    expect(lamaran.length, 1);
    expect(lamaran.first['status_lamaran'], 'diproses');

    final saved = await localDb.getCachedSavedJobsByPelamar(2);
    expect(saved.length, 1);
    expect(saved.first['id_post_pekerjaan'], 1);
  });

  test(
      'Tahap 2 Hybrid: Login & update profil saat Online tersimpan ke SQLite dan tetap terbaca saat Offline',
      () async {
    final loginApi = LoginAPI();
    final pelamarApi = Pelamarapi();
    final meApi = meAPI();
    final perusahaanApi = PerusahaanAPI();

    // 1. Online: login sebagai luthfi & tarik daftar perusahaan
    NetworkService.instance.debugOverrideOnline = true;
    final loginRes = await loginApi.login('luthfi', 'password123');
    expect(loginRes['status'], isTrue);
    expect(await loginApi.getActiveRole(), 'pelamar');

    final onlineCompanies = await perusahaanApi.getAllPerusahaan();
    expect(onlineCompanies, isNotEmpty);

    // Update profil saat online -> harus ikut memperbarui cache SQLite
    await pelamarApi.updateDataPelamar(
      idpelamar: 2,
      firstname: 'Luthfi',
      lastname: 'Rezkiansyah',
      email: 'luthfi@gmail.com',
      aboutme: 'Engineer manufaktur industri presisi.',
    );

    // 2. Matikan jaringan (Offline): meAPI & PerusahaanAPI harus menyajikan data update terakhir dari SQLite
    NetworkService.instance.debugOverrideOnline = false;
    final offlineProfile = await meApi.getUserProfile();
    expect(offlineProfile['status'], isTrue);
    expect(offlineProfile['source'], 'offline_cache');
    expect(offlineProfile['data']['last_name'], 'Rezkiansyah');
    expect(
      offlineProfile['data']['about_me'],
      'Engineer manufaktur industri presisi.',
    );

    final offlineCompanies = await perusahaanApi.getAllPerusahaan();
    expect(offlineCompanies.length, onlineCompanies.length);

    final astraDetail = await perusahaanApi.getPerusahaanByIDPerusahaan(1);
    expect(astraDetail, isNotEmpty);
    expect(astraDetail.first['nama_perusahaan'], 'PT Astra Otoparts Tbk');

    // 3. Logout harus membersihkan cache profil pengguna aktif
    await loginApi.logout();
    expect(await loginApi.getActiveRole(), isNull);
    expect(await localDb.getCachedUserProfile(), isNull);
  });
}
