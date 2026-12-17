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

  group('Autentikasi & Manajemen Sesi', () {
    test('Login pelamar menggunakan username dan email berhasil', () async {
      final loginApi = LoginAPI();
      final meApi = meAPI();

      final resByUsername = await loginApi.login('rafif', 'password123');
      expect(resByUsername['status'], isTrue);

      final profile = await meApi.getUserProfile();
      expect(profile['status'], isTrue);
      expect(profile['data']['role'], 'pelamar');
      expect(profile['data']['id_pelamar'], 1);
      expect(profile['data']['email'], 'rafif@gmail.com');
    });

    test('Login HRD mengembalikan role perusahaan dan ID perusahaan yang tepat',
        () async {
      final loginApi = LoginAPI();
      final meApi = meAPI();

      final res = await loginApi.login('arvin', 'password123');
      expect(res['status'], isTrue);

      final profile = await meApi.getUserProfile();
      expect(profile['data']['role'], 'perusahaan');
      expect(profile['data']['id_perusahaan'], 8);
      expect(profile['data']['nama_perusahaan'], 'PT Sentosa Makmur');
    });

    test('Login gagal jika password tidak sesuai', () async {
      final res = await LoginAPI().login('rafif@gmail.com', 'salah123');
      expect(res['status'], isFalse);
    });

    test('Registrasi pelamar baru dapat langsung login dan menolak duplikat',
        () async {
      final pelamarApi = Pelamarapi();
      final loginApi = LoginAPI();

      final createRes = await pelamarApi.createAccount(
        'Andi',
        'Pratama',
        'andi.pratama@test.com',
        'rahasia123',
        username: 'andi_p',
      );
      expect(createRes['status'], isTrue);

      final duplicateRes = await pelamarApi.createAccount(
        'Andi',
        'Lain',
        'andi.pratama@test.com',
        'rahasia123',
        username: 'andi_lain',
      );
      expect(duplicateRes['status'], isFalse);

      final loginRes = await loginApi.login('andi_p', 'rahasia123');
      expect(loginRes['status'], isTrue);
    });

    test('Registrasi perusahaan baru dapat langsung login', () async {
      final perusahaanApi = PerusahaanAPI();
      final loginApi = LoginAPI();

      final created = await perusahaanApi.createAccount(
        'hrd@bajaindonesia.co.id',
        'pabrik123',
        'PT Baja Indonesia Mandiri',
      );
      expect(created, isTrue);

      final duplicate = await perusahaanApi.createAccount(
        'hrd@bajaindonesia.co.id',
        'pabrik123',
        'PT Baja Indonesia Mandiri',
      );
      expect(duplicate, isFalse);

      final loginRes =
          await loginApi.login('hrd@bajaindonesia.co.id', 'pabrik123');
      expect(loginRes['status'], isTrue);
    });

    test('Logout membersihkan data CV dan profil agar tidak bocor antar akun',
        () async {
      final loginApi = LoginAPI();
      final pelamarApi = Pelamarapi();
      final meApi = meAPI();

      await loginApi.login('rafif', 'password123');
      await pelamarApi.updateCV(
        idpelamar: 1,
        imagePath: File('dummy_path/CV_Rafif_Baru.pdf'),
      );
      await pelamarApi.updateDataPelamar(
        idpelamar: 1,
        firstname: 'Rafif',
        lastname: 'Purnomo',
        email: 'rafif@gmail.com',
        aboutme: 'Spesialis perakitan otomotif 3 tahun.',
      );

      final rafifProfile = await meApi.getUserProfile();
      expect(rafifProfile['data']['cv'], 'CV_Rafif_Baru.pdf');
      expect(rafifProfile['data']['about_me'],
          'Spesialis perakitan otomotif 3 tahun.');

      await loginApi.logout();

      await loginApi.login('luthfi', 'password123');
      final luthfiProfile = await meApi.getUserProfile();
      expect(luthfiProfile['data']['email'], 'luthfi@gmail.com');
      expect(luthfiProfile['data']['cv'], isNull);
    });
  });

  group('Lowongan, Lamaran, & Seleksi HRD', () {
    test('Pasang lowongan baru, detail gaji/tipe tampil, dan buka/tutup status',
        () async {
      final postingApi = Postingpekerjaanapi();

      final posted = await postingApi.postingPekerjaann(
        1,
        'Teknisi Otomasi PLC',
        'Kawasan GIIC Cikarang',
        'Merawat panel kontrol PLC lini produksi.',
        'D3 Mekatronika / Elektro.',
        tipe: 'Kontrak',
        gaji: 'Rp 6.5 - 8.0 Juta',
      );
      expect(posted, isTrue);

      final jobs = await postingApi.getPostPekerjaan(1);
      final newJob =
          jobs.firstWhere((j) => j['posisi'] == 'Teknisi Otomasi PLC');
      expect(newJob['tipe'], 'Kontrak');
      expect(newJob['gaji'], 'Rp 6.5 - 8.0 Juta');
      expect(newJob['status'], 'tersedia');

      final int jobId = newJob['id_post_pekerjaan'];
      await postingApi.ubahStatusPekerjaann(jobId, 'ditutup');
      final detailClosed = await postingApi.detailsJob(jobId);
      expect(detailClosed.first['status'], 'ditutup');

      await postingApi.ubahStatusPekerjaann(jobId, 'tersedia');
      final detailReopened = await postingApi.detailsJob(jobId);
      expect(detailReopened.first['status'], 'tersedia');
    });

    test(
        'Pelamar melamar lowongan -> muncul di HRD -> HRD menerima -> status terbarui',
        () async {
      final loginApi = LoginAPI();
      final melamarApi = MelamarPekerjaanapi();
      final postingApi = Postingpekerjaanapi();

      await loginApi.login('luthfi', 'password123');

      // Lamar ke lowongan id 4 (id_perusahaan: 4 - PT Krakatau Steel)
      final applyRes = await melamarApi.lamarPekerjaan(4, 2);
      expect(applyRes['success'], isTrue);

      // Cegah duplikasi lamaran pada lowongan yang sama
      final duplicateApply = await melamarApi.lamarPekerjaan(4, 2);
      expect(duplicateApply['success'], isFalse);

      // Pastikan muncul di daftar pelamar perusahaan id 4
      final companyApplicants = await postingApi.getPelamarByCompanyId(4);
      final luthfiApplication = companyApplicants.firstWhere(
        (a) => a['id_pelamar'] == 2 && a['id_post_pekerjaan'] == 4,
      );
      expect(luthfiApplication['status_lamaran'], 'diproses');

      final int idLamaran = luthfiApplication['id_lamaran_pekerjaan'];
      final updated = await melamarApi.ubahStatusPelamar('diterima', idLamaran);
      expect(updated, isTrue);

      final detailForPelamar =
          await melamarApi.getDetailPostinganByIdPostingan(idLamaran);
      expect(detailForPelamar['status_lamaran'], 'diterima');
    });

    test('Pekerjaan tersimpan (Saved Jobs) terisolasi per pelamar', () async {
      final savedApi = SavedJobsApi();

      final savedPelamar2Before = await savedApi.getSavedJobsByIDPelamar(2);
      expect(savedPelamar2Before, isEmpty);

      final saveRes = await savedApi.savedJobs(3, 2);
      expect(saveRes['saved'], isTrue);

      final savedPelamar2After = await savedApi.getSavedJobsByIDPelamar(2);
      expect(savedPelamar2After.length, 1);
      expect(savedPelamar2After.first['id_post_pekerjaan'], 3);
    });
  });
}
