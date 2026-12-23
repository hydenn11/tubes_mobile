import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:rekanpabrik/api/login_api.dart';
import 'package:rekanpabrik/api/me_api.dart';
import 'package:rekanpabrik/api/melamar_pekerjaan_api.dart';
import 'package:rekanpabrik/api/pelamar_api.dart';
import 'package:rekanpabrik/api/perusahaan_api.dart';
import 'package:rekanpabrik/api/posting_pekerjaan_api.dart';
import 'package:rekanpabrik/api/saved_jobs_api.dart';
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

  test(
      'Tahap 3 Hybrid: Lowongan baru & bookmark saat Online tetap tampil saat Offline dan ikut terupdate saat Online lagi',
      () async {
    final postApi = Postingpekerjaanapi();
    final savedApi = SavedJobsApi();

    // 1. Online: HRD menerbitkan lowongan baru & Pelamar (id=2) menyimpannya
    NetworkService.instance.debugOverrideOnline = true;
    await postApi.getAllPostPekerjaan();

    final posted = await postApi.postingPekerjaann(
      1,
      'Teknisi Robotik Lini Welding',
      'Kawasan GIIC Cikarang',
      'Merawat lengan robot welding di lini perakitan.',
      'Minimal D3 Elektronika / Mekatronika.',
      tipe: 'Penuh Waktu',
      gaji: 'Rp 8.0 - 10.0 Juta',
    );
    expect(posted, isTrue);

    final companyJobsOnline = await postApi.getPostPekerjaan(1);
    final int newJobId = companyJobsOnline.first['id_post_pekerjaan'] as int;
    expect(companyJobsOnline.first['posisi'], 'Teknisi Robotik Lini Welding');

    final saveRes = await savedApi.savedJobs(newJobId, 2);
    expect(saveRes['success'], isTrue);
    expect(saveRes['saved'], isTrue);

    // 2. Matikan jaringan (Offline): lowongan baru & saved jobs tetap tampil dari SQLite
    NetworkService.instance.debugOverrideOnline = false;
    final offlineAllJobs = await postApi.getAllPostPekerjaan();
    expect(
      offlineAllJobs.any((j) => j['id_post_pekerjaan'] == newJobId),
      isTrue,
    );

    final offlineDetail = await postApi.detailsJob(newJobId);
    expect(offlineDetail, isNotEmpty);
    expect(offlineDetail.first['gaji'], 'Rp 8.0 - 10.0 Juta');

    final offlineSaved = await savedApi.getSavedJobsByIDPelamar(2);
    expect(offlineSaved.length, 1);
    expect(offlineSaved.first['posisi'], 'Teknisi Robotik Lini Welding');
    expect(offlineSaved.first['company_name'], 'PT Astra Otoparts Tbk');

    // Saat offline, aksi ubah simpanan ditolak dengan aman tanpa merusak cache
    final offlineToggle = await savedApi.savedJobs(newJobId, 2);
    expect(offlineToggle['success'], isFalse);

    // 3. Online lagi: HRD menutup lowongan -> status di cache SQLite ikut terupdate
    NetworkService.instance.debugOverrideOnline = true;
    await postApi.ubahStatusPekerjaann(newJobId, 'ditutup');

    // 4. Matikan jaringan lagi (Offline): data offline memakai status 'ditutup' terbaru
    NetworkService.instance.debugOverrideOnline = false;
    final offlineDetailAfterUpdate = await postApi.detailsJob(newJobId);
    expect(offlineDetailAfterUpdate.first['status'], 'ditutup');

    // Bersihkan data uji saat online kembali
    NetworkService.instance.debugOverrideOnline = true;
    await savedApi.savedJobs(newJobId, 2);
    await postApi.hapusPekerjaan(newJobId);
  });

  test(
      'Tahap 4 Hybrid: Kirim lamaran & keputusan HRD saat Online tersinkron ke SQLite dan akurat saat Offline',
      () async {
    final loginApi = LoginAPI();
    final postApi = Postingpekerjaanapi();
    final melamarApi = MelamarPekerjaanapi();

    // 1. Online: HRD memposting lowongan baru & Pelamar (id=3, Rakean) melamar
    NetworkService.instance.debugOverrideOnline = true;
    await postApi.postingPekerjaann(
      1,
      'Teknisi Panel Listrik Pabrik',
      'Kawasan GIIC Cikarang',
      'Perawatan panel distribusi listrik pabrik.',
      'SMK/D3 Teknik Listrik Industri.',
    );
    final jobs = await postApi.getPostPekerjaan(1);
    final int jobId = jobs.first['id_post_pekerjaan'] as int;

    await loginApi.login('rakean', 'password123');
    final applyRes = await melamarApi.lamarPekerjaan(jobId, 3);
    expect(applyRes['success'], isTrue);

    // Sinkronkan riwayat pelamar & daftar pelamar HRD saat online
    final onlineHistory = await melamarApi.gethistoryLamaran(3);
    expect(onlineHistory, isNotEmpty);
    final int idLamaran =
        onlineHistory.first['id_lamaran_pekerjaan'] as int;

    final onlineCompanyApplicants = await postApi.getPelamarByCompanyId(1);
    expect(
      onlineCompanyApplicants
          .any((p) => p['id_lamaran_pekerjaan'] == idLamaran),
      isTrue,
    );

    // 2. Matikan jaringan (Offline): Pelamar & HRD tetap dapat melihat data lamaran terakhir
    NetworkService.instance.debugOverrideOnline = false;
    final offlineHistory = await melamarApi.gethistoryLamaran(3);
    expect(offlineHistory.first['status_lamaran'], 'diproses');

    final offlineJobApplicants =
        await postApi.getPelamarByJob(jobId, 'Teknisi Panel Listrik Pabrik');
    expect(
      offlineJobApplicants.any((p) => p['id_pelamar'] == 3),
      isTrue,
    );

    final offlineCandidateDetail = await postApi.getDetailPelamar(idLamaran);
    expect(offlineCandidateDetail['first_name'], 'Rakean');

    // Saat offline, perubahan status HRD ditolak dengan aman
    expect(
      await melamarApi.ubahStatusPelamar('diterima', idLamaran),
      isFalse,
    );

    // 3. Online lagi: HRD menerima lamaran kandidat
    NetworkService.instance.debugOverrideOnline = true;
    final statusUpdated =
        await melamarApi.ubahStatusPelamar('diterima', idLamaran);
    expect(statusUpdated, isTrue);

    // 4. Matikan jaringan lagi (Offline): status di cache SQLite sudah terupdate menjadi 'diterima'
    NetworkService.instance.debugOverrideOnline = false;
    final offlineDetailAfterAccept =
        await melamarApi.getDetailPostinganByIdPostingan(idLamaran);
    expect(offlineDetailAfterAccept['status_lamaran'], 'diterima');

    final offlineHistoryAfterAccept = await melamarApi.gethistoryLamaran(3);
    expect(offlineHistoryAfterAccept.first['status_lamaran'], 'diterima');

    // Bersihkan lowongan uji
    NetworkService.instance.debugOverrideOnline = true;
    await postApi.hapusPekerjaan(jobId);
  });
}
