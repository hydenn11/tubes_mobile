import 'dart:io';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:rekanpabrik/api/me_api.dart';
import 'package:rekanpabrik/api/pelamar_api.dart';
import 'package:rekanpabrik/components/pdf_preview_page.dart';
import 'package:rekanpabrik/shared/shared.dart';
import 'package:rekanpabrik/utils/cv_validator.dart';

class UploadCv extends StatefulWidget {
  const UploadCv({super.key});

  @override
  State<UploadCv> createState() => _UploadCvState();
}

class _UploadCvState extends State<UploadCv> {
  String? selectedFileName;
  int? selectedFileSizeBytes;
  String? validationError;
  bool isUploading = false;
  File? CV;
  Map<String, dynamic>? user;

  @override
  void initState() {
    super.initState();
    initUser();
  }

  Future<void> initUser() async {
    try {
      var response = await meAPI().getUserProfile();
      if (response['status'] == true && response['data'] != null) {
        if (!mounted) return;
        setState(() {
          user = Map<String, dynamic>.from(response['data'] as Map);
        });
      }
    } catch (_) {}
  }

  Future<void> pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (result != null && result.files.single.path != null) {
        final pickedFile = File(result.files.single.path!);
        final validation = await CvValidator.validateFile(pickedFile);

        if (!mounted) return;
        if (!validation.isValid) {
          setState(() {
            CV = null;
            selectedFileName = null;
            selectedFileSizeBytes = null;
            validationError = validation.errorMessage;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                validation.errorMessage ?? 'File PDF tidak valid.',
              ),
              backgroundColor: dangerColor,
            ),
          );
          return;
        }

        setState(() {
          selectedFileName = result.files.single.name;
          selectedFileSizeBytes = validation.fileSizeBytes;
          validationError = null;
          CV = pickedFile;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Gagal memilih file: $e")),
      );
    }
  }

  void clearSelectedFile() {
    setState(() {
      CV = null;
      selectedFileName = null;
      selectedFileSizeBytes = null;
      validationError = null;
    });
  }

  void openPreview() {
    if (CV == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PdfPreviewPage(
          filePath: CV!.path,
          title: selectedFileName ?? 'Pratinjau CV',
        ),
      ),
    );
  }

  Future<void> uploadFile(int idpelamar, File cvFile) async {
    final validation = await CvValidator.validateFile(cvFile);
    if (!mounted) return;
    if (!validation.isValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(validation.errorMessage ?? 'File tidak valid.'),
          backgroundColor: dangerColor,
        ),
      );
      return;
    }

    setState(() {
      isUploading = true;
    });

    try {
      bool status =
          await Pelamarapi().updateCV(idpelamar: idpelamar, imagePath: cvFile);

      if (!mounted) return;
      setState(() {
        isUploading = false;
      });

      if (status) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("CV berhasil diunggah!")),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Gagal mengunggah CV. Silakan coba lagi."),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isUploading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Gagal mengunggah file: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool hasFile = CV != null && selectedFileName != null;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: blackColor,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Unggah CV",
          style: TextStyle(
            fontFamily: 'poppins',
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: blackColor,
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                "Pilih File Curriculum Vitae (PDF)",
                style: TextStyle(
                  fontFamily: 'poppins',
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: blackColor,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                "Pastikan berkas berformat PDF (maksimal 5 MB) dengan data riwayat kerja dan keahlian terkini Anda.",
                style: TextStyle(
                  fontFamily: 'poppins',
                  fontSize: 13,
                  color: Color(0xFF64748B),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),

              InkWell(
                onTap: isUploading ? null : pickFile,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 28,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: validationError != null
                          ? dangerColor
                          : hasFile
                              ? darkMaroon
                              : const Color(0xFFCBD5E1),
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: darkMaroon.withOpacity(0.08),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          hasFile
                              ? Icons.picture_as_pdf_rounded
                              : Icons.cloud_upload_outlined,
                          size: 36,
                          color: darkMaroon,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        selectedFileName ?? "Ketuk untuk memilih file PDF",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'poppins',
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: hasFile
                              ? blackColor
                              : const Color(0xFF64748B),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        hasFile
                            ? "${CvValidator.formatFileSize(selectedFileSizeBytes ?? 0)} • File terpilih siap diunggah"
                            : "Format yang didukung: .pdf (maks. 5 MB)",
                        style: TextStyle(
                          fontFamily: 'poppins',
                          fontSize: 12,
                          color: hasFile
                              ? succesColor
                              : const Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (validationError != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 16,
                      color: dangerColor,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        validationError!,
                        style: TextStyle(
                          fontFamily: 'poppins',
                          fontSize: 12,
                          color: dangerColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],

              if (hasFile) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: isUploading ? null : openPreview,
                        icon: const Icon(Icons.visibility_outlined, size: 18),
                        label: const Text(
                          "Preview PDF",
                          style: TextStyle(
                            fontFamily: 'poppins',
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: darkMaroon,
                          side: BorderSide(color: darkMaroon),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    IconButton(
                      tooltip: 'Hapus pilihan file',
                      onPressed: isUploading ? null : clearSelectedFile,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: dangerColor,
                      ),
                      style: IconButton.styleFrom(
                        side: const BorderSide(color: Color(0xFFE2E8F0)),
                        padding: const EdgeInsets.all(12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ],
                ),
              ],

              const Spacer(),

              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: isUploading
                      ? null
                      : () {
                          if (CV == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Pilih file CV terlebih dahulu!"),
                              ),
                            );
                            return;
                          }
                          final rawId = user?['id_pelamar'];
                          final int? idpelamar = rawId is int
                              ? rawId
                              : int.tryParse(rawId?.toString() ?? '');
                          if (idpelamar == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: const Text(
                                  "Sesi pelamar tidak ditemukan. Silakan masuk ulang.",
                                ),
                                backgroundColor: dangerColor,
                              ),
                            );
                            return;
                          }
                          uploadFile(idpelamar, CV!);
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: darkMaroon,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: isUploading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          "Unggah CV",
                          style: TextStyle(
                            fontFamily: 'poppins',
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
