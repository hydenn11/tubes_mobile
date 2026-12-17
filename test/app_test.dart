import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rekanpabrik/api/login_api.dart';
import 'package:rekanpabrik/api/me_api.dart';
import 'package:rekanpabrik/api/melamar_pekerjaan_api.dart';
import 'package:rekanpabrik/api/pelamar_api.dart';
import 'package:rekanpabrik/api/perusahaan_api.dart';
import 'package:rekanpabrik/api/posting_pekerjaan_api.dart';
import 'package:rekanpabrik/api/saved_jobs_api.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Autentikasi Pelamar dan penolakan kata sandi salah', () async {
    final loginApi = LoginAPI();
    final meApi = meAPI();

    final badRes = await loginApi.login('rafif', 'salah123');
    expect(badRes['status'], isFalse);

    final okRes = await loginApi.login('rafif@gmail.com', 'password123');
    expect(okRes['status'], isTrue);

    final profile = await meApi.getUserProfile();
    expect(profile['status'], isTrue);
    expect(profile['data']['role'], 'pelamar');
    expect(profile['data']['id_pelamar'], 1);
    expect(profile['data']['first_name'], 'Rafif');
  });

  test('Autentikasi HRD memetakan perusahaan dengan benar', () async {
    final loginApi = LoginAPI();
    final meApi = meAPI();

    final okRes = await loginApi.login('arvin', 'password123');
    expect(okRes['status'], isTrue);

    final profile = await meApi.getUserProfile();
    expect(profile['status'], isTrue);
    expect(profile['data']['role'], 'perusahaan');
    expect(profile['data']['id_perusahaan'], 1);
    expect(profile['data']['nama_perusahaan'], 'PT Astra Otoparts Tbk');
  });

  test('Registrasi akun Pelamar baru dan validasi duplikat', () async {
    final pelamarApi = Pelamarapi();
    final loginApi = LoginAPI();

    final createRes = await pelamarApi.createAccount(
      'Dimas',
      'Saputra',
      'dimas.saputra@gmail.com',
      'rahasia123',
      username: 'dimassaputra',
    );
    expect(createRes['status'], isTrue);

    final dupEmail = await pelamarApi.createAccount(
      'Dimas',
      'Lain',
      'dimas.saputra@gmail.com',
      'rahasia123',
    );
    expect(dupEmail['status'], isFalse);

    final loginRes = await loginApi.login('dimassaputra', 'rahasia123');
    expect(loginRes['status'], isTrue);
  });

  test('Registrasi akun Perusahaan baru dan validasi duplikat', () async {
    final perusahaanApi = PerusahaanAPI();
    final loginApi = LoginAPI();
    final meApi = meAPI();

    final created = await perusahaanApi.createAccount(
      'hrd@ptsinarlogam.co.id',
      'pabrik123',
      'PT Sinar Logam Industri',
    );
    expect(created, isTrue);

    final duplicate = await perusahaanApi.createAccount(
      'hrd@ptsinarlogam.co.id',
      'pabrik123',
      'PT Sinar Logam Industri',
    );
    expect(duplicate, isFalse);

    final loginRes = await loginApi.login('hrd@ptsinarlogam.co.id', 'pabrik123');
    expect(loginRes['status'], isTrue);

    final profile = await meApi.getUserProfile();
    expect(profile['data']['role'], 'perusahaan');
    expect(profile['data']['nama_perusahaan'], 'PT Sinar Logam Industri');
  });

  test('Isolasi sesi saat logout mencegah kebocoran CV dan profil antar akun',
      () async {
    final loginApi = LoginAPI();
    final pelamarApi = Pelamarapi();
    final meApi = meAPI();

    await loginApi.login('rafif', 'password123');
    await pelamarApi.updateCV(
      idpelamar: 1,
      imagePath: File('C:\\dokumen\\CV_Rafif_Terbaru.pdf'),
    );
    await pelamarApi.updateDataPelamar(
      idpelamar: 1,
      firstname: 'Rafif',
      lastname: 'Purnomo',
      email: 'rafif@gmail.com',
      aboutme: 'Teknisi perakitan berpengalaman 4 tahun.',
    );

    final rafifProfile = await meApi.getUserProfile();
    expect(rafifProfile['data']['cv'], 'CV_Rafif_Terbaru.pdf');
    expect(
      rafifProfile['data']['about_me'],
      'Teknisi perakitan berpengalaman 4 tahun.',
    );

    await loginApi.logout();
    await loginApi.login('luthfi', 'password123');

    final luthfiProfile = await meApi.getUserProfile();
    expect(luthfiProfile['data']['id_pelamar'], 2);
    expect(luthfiProfile['data']['cv'], isNull);
    expect(
      luthfiProfile['data']['about_me'],
      isNot('Teknisi perakitan berpengalaman 4 tahun.'),
    );
  });

  test('Siklus lowongan HRD: posting, tutup, buka kembali, dan hapus',
      () async {
    final postApi = Postingpekerjaanapi();

    final before = await postApi.getPostPekerjaan(1);
    final posted = await postApi.postingPekerjaann(
      1,
      'Supervisor Produksi Shift Malam',
      'Kawasan GIIC Cikarang',
      'Mengawasi jalannya lini perakitan shift malam.',
      'Minimal D3 Teknik Industri dan pengalaman 2 tahun.',
      tipe: 'Penuh Waktu',
      gaji: 'Rp 7.0 - 9.0 Juta',
    );
    expect(posted, isTrue);

    final after = await postApi.getPostPekerjaan(1);
    expect(after.length, before.length + 1);
    final int newJobId = after.first['id_post_pekerjaan'] as int;
    expect(after.first['gaji'], 'Rp 7.0 - 9.0 Juta');

    await postApi.ubahStatusPekerjaann(newJobId, 'ditutup');
    var detail = await postApi.detailsJob(newJobId);
    expect(detail.first['status'], 'ditutup');

    // Melamar ke lowongan yang sudah ditutup harus ditolak
    final melamarApi = MelamarPekerjaanapi();
    final closedApply = await melamarApi.lamarPekerjaan(newJobId, 2);
    expect(closedApply['success'], isFalse);

    await postApi.ubahStatusPekerjaann(newJobId, 'terbuka');
    detail = await postApi.detailsJob(newJobId);
    expect(detail.first['status'], 'terbuka');

    final deleted = await postApi.hapusPekerjaan(newJobId);
    expect(deleted, isTrue);
  });

  test('Sinkronisasi lamaran Pelamar ke daftar HRD dan pembaruan status',
      () async {
    final loginApi = LoginAPI();
    final postApi = Postingpekerjaanapi();
    final melamarApi = MelamarPekerjaanapi();

    await postApi.postingPekerjaann(
      1,
      'Operator Forklift Gudang',
      'Kawasan Industri Cikarang',
      'Mengoperasikan forklift di gudang bahan baku.',
      'Memiliki SIO Forklift aktif.',
    );
    final jobs = await postApi.getPostPekerjaan(1);
    final int jobId = jobs.first['id_post_pekerjaan'] as int;

    await loginApi.login('luthfi', 'password123');
    final applyRes = await melamarApi.lamarPekerjaan(jobId, 2);
    expect(applyRes['success'], isTrue);

    // Duplikasi lamaran ke lowongan yang sama dicegah
    final dupRes = await melamarApi.lamarPekerjaan(jobId, 2);
    expect(dupRes['success'], isFalse);

    // Muncul di halaman HRD (per perusahaan & per posisi)
    final companyApplicants = await postApi.getPelamarByCompanyId(1);
    final matched = companyApplicants
        .where((p) =>
            p['id_pelamar'] == 2 && p['id_post_pekerjaan'] == jobId)
        .toList();
    expect(matched.length, 1);

    final jobApplicants =
        await postApi.getPelamarByJob(jobId, 'Operator Forklift Gudang');
    expect(jobApplicants.any((p) => p['id_pelamar'] == 2), isTrue);

    // HRD menerima lamaran -> tercermin di riwayat pelamar
    final int idLamaran = matched.first['id_lamaran_pekerjaan'] as int;
    final updated = await melamarApi.ubahStatusPelamar('diterima', idLamaran);
    expect(updated, isTrue);

    final detailLamaran =
        await melamarApi.getDetailPostinganByIdPostingan(idLamaran);
    expect(detailLamaran['status'], 'diterima');

    await postApi.hapusPekerjaan(jobId);
  });

  test('Isolasi lowongan tersimpan (SavedJobsApi) per ID Pelamar', () async {
    final savedApi = SavedJobsApi();

    final savedPelamar1 = await savedApi.getSavedJobsByIDPelamar(1);
    final savedPelamar2Awal = await savedApi.getSavedJobsByIDPelamar(2);
    expect(savedPelamar1, isNotEmpty);
    expect(savedPelamar2Awal, isEmpty);

    final saveRes = await savedApi.savedJobs(3, 2);
    expect(saveRes['saved'], isTrue);
    expect((await savedApi.getSavedJobsByIDPelamar(2)).length, 1);

    final unsaveRes = await savedApi.savedJobs(3, 2);
    expect(unsaveRes['saved'], isFalse);
    expect(await savedApi.getSavedJobsByIDPelamar(2), isEmpty);
  });
}
