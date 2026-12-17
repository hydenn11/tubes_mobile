import 'dart:io';

import 'package:flutter/material.dart';
import 'package:rekanpabrik/api/melamar_pekerjaan_api.dart';
import 'package:rekanpabrik/api/posting_pekerjaan_api.dart';
import 'package:rekanpabrik/shared/shared.dart';
import 'package:rekanpabrik/utils/safe_image.dart';
import 'package:url_launcher/url_launcher.dart';

class Detailpelamar extends StatefulWidget {
  final int id_lamaran_perusahaan;

  const Detailpelamar({super.key, required this.id_lamaran_perusahaan});

  @override
  State<Detailpelamar> createState() => _DetailpelamarState();
}

class _DetailpelamarState extends State<Detailpelamar> {
  Map<String, dynamic>? pelamar;
  bool isLoading = true;
  bool isSubmitting = false;

  @override
  void initState() {
    super.initState();
    fetchDetailPelamar(widget.id_lamaran_perusahaan);
  }

  Future<void> fetchDetailPelamar(int idLamaranPekerjaan) async {
    try {
      final data =
          await Postingpekerjaanapi().getDetailPelamar(idLamaranPekerjaan);
      if (!mounted) return;
      setState(() {
        pelamar = data.isNotEmpty ? data : null;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Terjadi kesalahan: $e')),
      );
    }
  }

  Future<void> updateStatus(String status, int idlamaranpekerjaan) async {
    setState(() {
      isSubmitting = true;
    });
    try {
      final bool result = await MelamarPekerjaanapi()
          .ubahStatusPelamar(status, idlamaranpekerjaan);

      if (!mounted) return;
      setState(() {
        isSubmitting = false;
      });

      if (result) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: status == 'diterima' ? succesColor : dangerColor,
            content: Text(
              status == 'diterima'
                  ? 'Pelamar berhasil diterima!'
                  : 'Lamaran pelamar telah ditolak.',
              style: const TextStyle(fontFamily: 'poppins'),
            ),
          ),
        );
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal memperbarui status lamaran.')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isSubmitting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Terjadi kesalahan: $e')),
      );
    }
  }

  Color _statusBgColor(String status) {
    switch (status.toLowerCase()) {
      case 'diterima':
        return const Color(0xFFECFDF5);
      case 'ditolak':
        return const Color(0xFFFEF2F2);
      default:
        return const Color(0xFFFFFBEB);
    }
  }

  Color _statusTextColor(String status) {
    switch (status.toLowerCase()) {
      case 'diterima':
        return const Color(0xFF047857);
      case 'ditolak':
        return const Color(0xFFB91C1C);
      default:
        return const Color(0xFFB45309);
    }
  }

  String _statusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'diterima':
        return 'Diterima';
      case 'ditolak':
        return 'Ditolak';
      default:
        return 'Sedang Diproses';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: _buildAppBar(),
        body: Center(
          child: CircularProgressIndicator(color: darkMaroon),
        ),
      );
    }

    if (pelamar == null) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: _buildAppBar(),
        body: Center(
          child: Text(
            'Data pelamar tidak ditemukan.',
            style: TextStyle(
              fontFamily: 'poppins',
              fontSize: 14,
              color: greyColor,
            ),
          ),
        ),
      );
    }

    final String status =
        (pelamar!['status_lamaran'] ?? pelamar!['status'] ?? 'diproses')
            .toString()
            .toLowerCase();
    final String firstName = (pelamar!['first_name'] ?? '-').toString();
    final String lastName = (pelamar!['last_name'] ?? '').toString();
    final String fullName = '$firstName $lastName'.trim();
    final String email = (pelamar!['email'] ?? '-').toString();
    final String phone =
        (pelamar!['nomor_telpon'] ?? pelamar!['phone'] ?? '-').toString();
    final String alamat = (pelamar!['alamat'] ?? '-').toString();
    final String posisi =
        (pelamar!['posisi_dilamar'] ?? pelamar!['posisi'] ?? '-').toString();
    final String aboutMe =
        (pelamar!['about_me'] ?? 'Tidak ada deskripsi profil.').toString();
    final String rawCv =
        (pelamar!['curriculum_vitae'] ?? pelamar!['link_cv'] ?? '').toString();
    final String cvFileName =
        rawCv.isNotEmpty ? rawCv.split(RegExp(r'[\\/]')).last : '';
    final avatarProvider =
        resolveSafeImageProvider(pelamar!['profile_pict']?.toString());

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _buildAppBar(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          children: [
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 46,
                    backgroundColor: const Color(0xFFF1F5F9),
                    backgroundImage: avatarProvider,
                    child: avatarProvider == null
                        ? Icon(Icons.person_rounded, size: 46, color: darkMaroon)
                        : null,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    fullName,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'poppins',
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: blackColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    posisi,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'poppins',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: _statusBgColor(status),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _statusLabel(status),
                      style: TextStyle(
                        fontFamily: 'poppins',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: _statusTextColor(status),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Divider(color: Color(0xFFE2E8F0), height: 1),
            const SizedBox(height: 20),
            Text(
              "Informasi Pelamar",
              style: TextStyle(
                fontFamily: 'poppins',
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: blackColor,
              ),
            ),
            const SizedBox(height: 14),
            _buildInfoRow("Nama Depan", firstName),
            const SizedBox(height: 10),
            _buildInfoRow("Nama Belakang", lastName.isNotEmpty ? lastName : "-"),
            const SizedBox(height: 10),
            _buildInfoRow("Email", email),
            const SizedBox(height: 10),
            _buildInfoRow("No. Telepon", phone),
            const SizedBox(height: 10),
            _buildInfoRow("Alamat", alamat),
            const SizedBox(height: 10),
            _buildInfoRow("Posisi Dilamar", posisi),
            const SizedBox(height: 20),
            const Divider(color: Color(0xFFE2E8F0), height: 1),
            const SizedBox(height: 20),
            Text(
              "Ringkasan Profil",
              style: TextStyle(
                fontFamily: 'poppins',
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: blackColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              aboutMe,
              style: const TextStyle(
                fontFamily: 'poppins',
                fontSize: 13.5,
                color: Color(0xFF475569),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            const Divider(color: Color(0xFFE2E8F0), height: 1),
            const SizedBox(height: 20),
            Text(
              "Dokumen Lamaran",
              style: TextStyle(
                fontFamily: 'poppins',
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: blackColor,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  Icon(Icons.picture_as_pdf_rounded,
                      color: darkMaroon, size: 26),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          cvFileName.isNotEmpty
                              ? cvFileName
                              : 'Berkas CV belum dilampirkan',
                          style: TextStyle(
                            fontFamily: 'poppins',
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: blackColor,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          "Curriculum Vitae (PDF)",
                          style: TextStyle(
                            fontFamily: 'poppins',
                            fontSize: 11.5,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (cvFileName.isNotEmpty)
                    TextButton(
                      onPressed: () =>
                          _handleOpenCV(rawCv, cvFileName, fullName),
                      child: Text(
                        "Buka CV",
                        style: TextStyle(
                          fontFamily: 'poppins',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: darkMaroon,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            if (status != 'diterima' && status != 'ditolak')
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        onPressed: isSubmitting
                            ? null
                            : () async {
                                final confirm = await _showConfirmDialog(
                                  context,
                                  title: 'Tolak Lamaran?',
                                  message:
                                      'Apakah Anda yakin ingin menolak lamaran dari $fullName?',
                                  confirmColor: dangerColor,
                                  confirmText: 'Tolak',
                                );
                                if (confirm == true) {
                                  final int idLamaran =
                                      pelamar!['id_lamaran_pekerjaan'];
                                  await updateStatus('ditolak', idLamaran);
                                }
                              },
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: dangerColor, width: 1.4),
                          foregroundColor: dangerColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Tolak',
                          style: TextStyle(
                            fontFamily: 'poppins',
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: isSubmitting
                            ? null
                            : () async {
                                final confirm = await _showConfirmDialog(
                                  context,
                                  title: 'Terima Pelamar?',
                                  message:
                                      'Apakah Anda yakin ingin menerima $fullName untuk posisi $posisi?',
                                  confirmColor: succesColor,
                                  confirmText: 'Terima',
                                );
                                if (confirm == true) {
                                  final int idLamaran =
                                      pelamar!['id_lamaran_pekerjaan'];
                                  await updateStatus('diterima', idLamaran);
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: succesColor,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Terima Pelamar',
                          style: TextStyle(
                            fontFamily: 'poppins',
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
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
        'Detail Pelamar',
        style: TextStyle(
          fontFamily: 'poppins',
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: blackColor,
        ),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(
          color: const Color(0xFFF1F5F9),
          height: 1,
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: 'poppins',
              fontSize: 13,
              color: Color(0xFF64748B),
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontFamily: 'poppins',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: blackColor,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _handleOpenCV(
      String cvPath, String cvFileName, String applicantName) async {
    if (cvPath.startsWith('http://') || cvPath.startsWith('https://')) {
      final uri = Uri.tryParse(cvPath);
      if (uri != null && await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return;
      }
    }

    final localFile = File(cvPath);
    final bool fileExistsLocally = localFile.existsSync();

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Icon(Icons.picture_as_pdf_rounded, color: darkMaroon, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  "Ringkasan Berkas CV",
                  style: TextStyle(
                    fontFamily: 'poppins',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: blackColor,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Nama Berkas: $cvFileName",
                style: TextStyle(
                  fontFamily: 'poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: blackColor,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                "Pelamar: $applicantName",
                style: const TextStyle(
                  fontFamily: 'poppins',
                  fontSize: 12.5,
                  color: Color(0xFF475569),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                fileExistsLocally
                    ? "Lokasi berkas tersimpan di perangkat: $cvPath"
                    : "Berkas CV kandidat terlampir pada sistem lamaran RekanPabrik.",
                style: const TextStyle(
                  fontFamily: 'poppins',
                  fontSize: 12,
                  color: Color(0xFF64748B),
                  height: 1.4,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: Text(
                "Tutup",
                style: TextStyle(
                  fontFamily: 'poppins',
                  fontWeight: FontWeight.w600,
                  color: darkMaroon,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<bool?> _showConfirmDialog(
    BuildContext context, {
    required String title,
    required String message,
    required Color confirmColor,
    required String confirmText,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            title,
            style: TextStyle(
              fontFamily: 'poppins',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: blackColor,
            ),
          ),
          content: Text(
            message,
            style: const TextStyle(
              fontFamily: 'poppins',
              fontSize: 13,
              color: Color(0xFF475569),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text(
                'Batal',
                style: TextStyle(
                  fontFamily: 'poppins',
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: confirmColor,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                confirmText,
                style: const TextStyle(
                  fontFamily: 'poppins',
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
