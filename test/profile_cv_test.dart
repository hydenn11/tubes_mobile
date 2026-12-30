import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:rekanpabrik/api/login_api.dart';
import 'package:rekanpabrik/api/me_api.dart';
import 'package:rekanpabrik/api/pelamar_api.dart';
import 'package:rekanpabrik/components/pdf_preview_page.dart';
import 'package:rekanpabrik/pages/pelamar/reset_pass_pelamar.dart';
import 'package:rekanpabrik/pages/pelamar/upload_cv.dart';
import 'package:rekanpabrik/utils/cv_validator.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tempDir = await Directory.systemTemp.createTemp('rekanpabrik_cv_test_');
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('CvValidator', () {
    test('formatFileSize memformat B, KB, dan MB dengan benar', () {
      expect(CvValidator.formatFileSize(-10), '0 B');
      expect(CvValidator.formatFileSize(512), '512 B');
      expect(CvValidator.formatFileSize(1536), '1.5 KB');
      expect(CvValidator.formatFileSize(2 * 1024 * 1024), '2.00 MB');
    });

    test('hasPdfSignature mendeteksi magic bytes PDF', () {
      expect(CvValidator.hasPdfSignature('%PDF-1.4\n'.codeUnits), isTrue);
      expect(CvValidator.hasPdfSignature('PNG\r\n'.codeUnits), isFalse);
      expect(CvValidator.hasPdfSignature([0x25, 0x50]), isFalse);
    });

    test('validateFile menerima file PDF valid', () async {
      final file = File(p.join(tempDir.path, 'cv_valid.pdf'));
      await file.writeAsBytes('%PDF-1.7\n%dummy content\n%%EOF'.codeUnits);

      final result = await CvValidator.validateFile(file);
      expect(result.isValid, isTrue);
      expect(result.errorMessage, isNull);
      expect(result.fileSizeBytes, greaterThan(0));
    });

    test('validateFile menolak file yang tidak ada', () async {
      final file = File(p.join(tempDir.path, 'tidak_ada.pdf'));
      final result = await CvValidator.validateFile(file);
      expect(result.isValid, isFalse);
      expect(result.errorMessage, contains('tidak ditemukan'));
    });

    test('validateFile menolak ekstensi bukan PDF', () async {
      final file = File(p.join(tempDir.path, 'cv_bukan_pdf.docx'));
      await file.writeAsBytes('%PDF-1.7'.codeUnits);

      final result = await CvValidator.validateFile(file);
      expect(result.isValid, isFalse);
      expect(result.errorMessage, contains('.pdf'));
    });

    test('validateFile menolak file PDF kosong', () async {
      final file = File(p.join(tempDir.path, 'kosong.pdf'));
      await file.writeAsBytes(<int>[]);

      final result = await CvValidator.validateFile(file);
      expect(result.isValid, isFalse);
      expect(result.errorMessage, contains('kosong'));
    });

    test('validateFile menolak file palsu berekstensi .pdf tanpa header PDF',
        () async {
      final file = File(p.join(tempDir.path, 'palsu.pdf'));
      await file.writeAsString('ini bukan file pdf asli');

      final result = await CvValidator.validateFile(file);
      expect(result.isValid, isFalse);
      expect(result.errorMessage, contains('bukan dokumen PDF'));
    });

    test('validateFile menolak file melebihi batas ukuran', () async {
      final file = File(p.join(tempDir.path, 'besar.pdf'));
      final content = <int>[
        ...'%PDF-1.4\n'.codeUnits,
        ...List<int>.filled(200, 0x20),
      ];
      await file.writeAsBytes(content);

      final result = await CvValidator.validateFile(file, maxBytes: 100);
      expect(result.isValid, isFalse);
      expect(result.errorMessage, contains('melebihi batas'));
    });
  });

  group('Pelamarapi Profil, CV, & Password', () {
    test('updateDataPelamar menyinkronkan data ke profil aktif', () async {
      final loginApi = LoginAPI();
      final pelamarApi = Pelamarapi();
      final meApi = meAPI();

      await loginApi.login('rafif', 'password123');
      final ok = await pelamarApi.updateDataPelamar(
        idpelamar: 1,
        firstname: 'Rafif',
        lastname: 'Pratama',
        email: 'rafif@gmail.com',
        aboutme: 'Berpengalaman mengoperasikan mesin CNC selama 3 tahun.',
      );
      expect(ok, isTrue);

      final profile = await meApi.getUserProfile();
      expect(profile['status'], isTrue);
      expect(profile['data']['last_name'], 'Pratama');
      expect(
        profile['data']['about_me'],
        'Berpengalaman mengoperasikan mesin CNC selama 3 tahun.',
      );
    });

    test('updateCV memperbarui nama berkas CV di profil pelamar', () async {
      final loginApi = LoginAPI();
      final pelamarApi = Pelamarapi();
      final meApi = meAPI();

      await loginApi.login('rafif', 'password123');
      final ok = await pelamarApi.updateCV(
        idpelamar: 1,
        imagePath: File(p.join(tempDir.path, 'CV_Rafif_2026.pdf')),
      );
      expect(ok, isTrue);

      final profile = await meApi.getUserProfile();
      expect(profile['data']['cv'], 'CV_Rafif_2026.pdf');
    });

    test('changePassword mengubah kata sandi login pelamar', () async {
      final loginApi = LoginAPI();
      final pelamarApi = Pelamarapi();

      await loginApi.login('rafif', 'password123');
      final changed = await pelamarApi.changePassword(
        idpelamar: 1,
        newPassword: 'passwordBaru99',
      );
      expect(changed, isTrue);

      await loginApi.logout();

      final oldPassLogin = await loginApi.login('rafif', 'password123');
      expect(oldPassLogin['status'], isFalse);

      final newPassLogin = await loginApi.login('rafif', 'passwordBaru99');
      expect(newPassLogin['status'], isTrue);
    });
  });

  group('Widget Tests', () {
    testWidgets('UploadCv menampilkan UI awal dan peringatan saat belum pilih file',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(home: UploadCv()));
      await tester.pump();

      expect(find.text('Unggah CV'), findsNWidgets(2));
      expect(find.text('Ketuk untuk memilih file PDF'), findsOneWidget);
      expect(find.text('Preview PDF'), findsNothing);

      await tester.tap(find.widgetWithText(ElevatedButton, 'Unggah CV'));
      await tester.pump();

      expect(find.text('Pilih file CV terlebih dahulu!'), findsOneWidget);
    });

    testWidgets('PdfPreviewPage menampilkan pesan error jika file tidak ada',
        (tester) async {
      final missingPath = p.join(tempDir.path, 'hilang.pdf');
      await tester.pumpWidget(
        MaterialApp(
          home: PdfPreviewPage(
            filePath: missingPath,
            title: 'CV_Test.pdf',
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();

      expect(find.text('CV_Test.pdf'), findsOneWidget);
      expect(find.text('File tidak ditemukan.'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);
    });

    testWidgets(
        'PdfPreviewPage menggunakan pdfViewerBuilder dan tampilkan halaman',
        (tester) async {
      final validFile = File(p.join(tempDir.path, 'CV_Valid.pdf'));
      await tester.runAsync(
        () => validFile.writeAsBytes('%PDF-1.7\n%test\n%%EOF'.codeUnits),
      );
      bool reportedReady = false;

      await tester.pumpWidget(
        MaterialApp(
          home: PdfPreviewPage(
            filePath: validFile.path,
            title: 'CV_Valid.pdf',
            pdfViewerBuilder: (context, resolvedPath, onReady, onPageChanged) {
              if (!reportedReady) {
                reportedReady = true;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  onReady(3);
                });
              }
              return Center(
                child: Text('Rendered: ${p.basename(resolvedPath)}'),
              );
            },
          ),
        ),
      );
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
        if (find.byType(CircularProgressIndicator).evaluate().isEmpty) {
          break;
        }
      }
      await tester.pump();

      expect(find.text('CV_Valid.pdf'), findsOneWidget);
      expect(find.text('Rendered: CV_Valid.pdf'), findsOneWidget);
      expect(find.text('1 / 3'), findsOneWidget);
      expect(find.text('Halaman 1 dari 3'), findsOneWidget);
      expect(find.text('Berikutnya'), findsOneWidget);
    });

    testWidgets('Resetpasspelamar memvalidasi kolom kosong, panjang, dan konfirmasi',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(home: Resetpasspelamar()));
      await tester.pump();

      await tester.tap(find.text('Simpan Password Baru'));
      await tester.pump();
      expect(find.text('Semua kolom kata sandi wajib diisi.'), findsOneWidget);

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), '123');
      await tester.enterText(fields.at(1), '123');
      await tester.tap(find.text('Simpan Password Baru'));
      await tester.pump();
      expect(find.text('Kata sandi minimal 6 karakter.'), findsOneWidget);

      await tester.enterText(fields.at(0), 'rahasia123');
      await tester.enterText(fields.at(1), 'berbeda123');
      await tester.tap(find.text('Simpan Password Baru'));
      await tester.pump();
      expect(find.text('Konfirmasi kata sandi tidak cocok.'), findsOneWidget);
    });
  });
}
