import 'dart:io';

/// Batas maksimum ukuran file CV (5 MB).
const int kMaxCvFileSizeBytes = 5 * 1024 * 1024;

/// Hasil validasi berkas CV PDF.
class CvValidationResult {
  final bool isValid;
  final String? errorMessage;
  final int fileSizeBytes;

  const CvValidationResult({
    required this.isValid,
    this.errorMessage,
    this.fileSizeBytes = 0,
  });

  const CvValidationResult.valid({required this.fileSizeBytes})
      : isValid = true,
        errorMessage = null;

  const CvValidationResult.invalid(String message, {this.fileSizeBytes = 0})
      : isValid = false,
        errorMessage = message;
}

/// Utilitas validasi & format informasi file CV PDF.
class CvValidator {
  CvValidator._();

  /// Memeriksa apakah byte awal file sesuai magic header PDF (`%PDF-`).
  static bool hasPdfSignature(List<int> bytes) {
    if (bytes.length < 5) return false;
    return bytes[0] == 0x25 && // %
        bytes[1] == 0x50 && // P
        bytes[2] == 0x44 && // D
        bytes[3] == 0x46 && // F
        bytes[4] == 0x2D; // -
  }

  /// Memvalidasi ekstensi, keberadaan, ukuran, dan header file PDF.
  static Future<CvValidationResult> validateFile(
    File file, {
    int maxBytes = kMaxCvFileSizeBytes,
  }) async {
    if (!await file.exists()) {
      return const CvValidationResult.invalid('File tidak ditemukan.');
    }

    final fileName = file.path.split(RegExp(r'[\\/]')).last;
    if (!fileName.toLowerCase().endsWith('.pdf')) {
      return const CvValidationResult.invalid(
        'Format file tidak didukung. Pilih berkas berformat .pdf.',
      );
    }

    final int fileSize = await file.length();
    if (fileSize == 0) {
      return const CvValidationResult.invalid(
        'File PDF kosong. Pilih berkas yang valid.',
      );
    }

    if (fileSize > maxBytes) {
      return CvValidationResult.invalid(
        'Ukuran file melebihi batas maksimal ${formatFileSize(maxBytes)}.',
        fileSizeBytes: fileSize,
      );
    }

    try {
      final headerBytes = await file.openRead(0, 5).fold<List<int>>(
            <int>[],
            (buffer, chunk) => buffer..addAll(chunk),
          );
      if (!hasPdfSignature(headerBytes)) {
        return CvValidationResult.invalid(
          'Isi berkas bukan dokumen PDF yang valid.',
          fileSizeBytes: fileSize,
        );
      }
    } catch (_) {
      return CvValidationResult.invalid(
        'Tidak dapat membaca isi berkas PDF.',
        fileSizeBytes: fileSize,
      );
    }

    return CvValidationResult.valid(fileSizeBytes: fileSize);
  }

  /// Memformat ukuran byte menjadi string yang mudah dibaca (B / KB / MB).
  static String formatFileSize(int bytes) {
    if (bytes < 0) return '0 B';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}
