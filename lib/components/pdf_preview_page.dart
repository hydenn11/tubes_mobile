import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:rekanpabrik/shared/shared.dart';
import 'package:rekanpabrik/utils/cv_validator.dart';
import 'package:url_launcher/url_launcher.dart';

/// Builder opsional untuk mengganti renderer PDF (berguna untuk widget test).
typedef PdfViewerBuilder = Widget Function(
  BuildContext context,
  String resolvedFilePath,
  void Function(int totalPages) onReady,
  void Function(int currentPage, int totalPages) onPageChanged,
);

/// Halaman pratinjau dokumen PDF yang dapat digunakan ulang (reusable)
/// baik dari file lokal perangkat maupun URL remote (mis. Supabase Storage).
class PdfPreviewPage extends StatefulWidget {
  final String? filePath;
  final String? pdfUrl;
  final String title;
  final PdfViewerBuilder? pdfViewerBuilder;

  const PdfPreviewPage({
    super.key,
    this.filePath,
    this.pdfUrl,
    this.title = 'Pratinjau CV (PDF)',
    this.pdfViewerBuilder,
  });

  @override
  State<PdfPreviewPage> createState() => _PdfPreviewPageState();
}

class _PdfPreviewPageState extends State<PdfPreviewPage> {
  bool _isLoading = true;
  bool _isTempFile = false;
  String? _resolvedPath;
  String? _errorMessage;
  int _fileSizeBytes = 0;
  int _currentPage = 0;
  int _totalPages = 0;
  PDFViewController? _pdfController;

  bool get _isNativePdfSupported {
    if (kIsWeb) return false;
    return Platform.isAndroid || Platform.isIOS;
  }

  @override
  void initState() {
    super.initState();
    _preparePdf();
  }

  @override
  void dispose() {
    if (_isTempFile && _resolvedPath != null) {
      final tempFile = File(_resolvedPath!);
      if (tempFile.existsSync()) {
        tempFile.delete().catchError((_) => tempFile);
      }
    }
    super.dispose();
  }

  Future<void> _preparePdf() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _resolvedPath = null;
      _currentPage = 0;
      _totalPages = 0;
    });

    try {
      final localPath = widget.filePath?.trim();
      final remoteUrl = widget.pdfUrl?.trim();

      if (localPath != null && localPath.isNotEmpty) {
        final file = File(localPath);
        final validation = await CvValidator.validateFile(file);
        if (!mounted) return;
        if (!validation.isValid) {
          setState(() {
            _isLoading = false;
            _errorMessage =
                validation.errorMessage ?? 'Berkas PDF tidak valid.';
          });
          return;
        }
        setState(() {
          _resolvedPath = file.path;
          _fileSizeBytes = validation.fileSizeBytes;
          _isTempFile = false;
          _isLoading = false;
        });
        return;
      }

      if (remoteUrl != null &&
          (remoteUrl.startsWith('http://') ||
              remoteUrl.startsWith('https://'))) {
        final uri = Uri.tryParse(remoteUrl);
        if (uri == null) {
          if (!mounted) return;
          setState(() {
            _isLoading = false;
            _errorMessage = 'URL dokumen PDF tidak valid.';
          });
          return;
        }

        final response = await http.get(uri).timeout(
              const Duration(seconds: 20),
            );
        if (response.statusCode != 200 || response.bodyBytes.isEmpty) {
          if (!mounted) return;
          setState(() {
            _isLoading = false;
            _errorMessage =
                'Gagal mengunduh dokumen PDF (HTTP ${response.statusCode}).';
          });
          return;
        }

        if (!CvValidator.hasPdfSignature(response.bodyBytes)) {
          if (!mounted) return;
          setState(() {
            _isLoading = false;
            _errorMessage = 'Dokumen dari server bukan berkas PDF yang valid.';
          });
          return;
        }

        final tempFilePath = p.join(
          Directory.systemTemp.path,
          'rekanpabrik_preview_${DateTime.now().millisecondsSinceEpoch}.pdf',
        );
        final tempFile = File(tempFilePath);
        await tempFile.writeAsBytes(response.bodyBytes, flush: true);

        if (!mounted) {
          if (tempFile.existsSync()) {
            await tempFile.delete();
          }
          return;
        }

        setState(() {
          _resolvedPath = tempFile.path;
          _fileSizeBytes = response.bodyBytes.length;
          _isTempFile = true;
          _isLoading = false;
        });
        return;
      }

      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Sumber dokumen PDF belum tersedia.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat pratinjau PDF. Periksa berkas atau koneksi.';
      });
    }
  }

  Future<void> _openExternally() async {
    final remoteUrl = widget.pdfUrl?.trim();
    if (remoteUrl != null &&
        (remoteUrl.startsWith('http://') || remoteUrl.startsWith('https://'))) {
      final uri = Uri.tryParse(remoteUrl);
      if (uri != null && await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return;
      }
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Tidak dapat membuka dokumen di aplikasi eksternal.'),
      ),
    );
  }

  Future<void> _goToPage(int pageIndex) async {
    if (_pdfController == null) return;
    if (pageIndex < 0 || pageIndex >= _totalPages) return;
    await _pdfController!.setPage(pageIndex);
  }

  @override
  Widget build(BuildContext context) {
    final bool hasRemoteUrl = widget.pdfUrl != null &&
        (widget.pdfUrl!.startsWith('http://') ||
            widget.pdfUrl!.startsWith('https://'));

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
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
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'poppins',
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: blackColor,
              ),
            ),
            if (_fileSizeBytes > 0)
              Text(
                CvValidator.formatFileSize(_fileSizeBytes),
                style: TextStyle(
                  fontFamily: 'poppins',
                  fontSize: 11,
                  color: greyColor,
                ),
              ),
          ],
        ),
        actions: [
          if (_totalPages > 0)
            Center(
              child: Container(
                margin: const EdgeInsets.only(right: 12),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: darkMaroon.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_currentPage + 1} / $_totalPages',
                  style: TextStyle(
                    fontFamily: 'poppins',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: darkMaroon,
                  ),
                ),
              ),
            ),
          if (hasRemoteUrl)
            IconButton(
              tooltip: 'Buka di aplikasi lain',
              icon: Icon(Icons.open_in_new_rounded, color: blackColor, size: 20),
              onPressed: _openExternally,
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: const Color(0xFFE2E8F0)),
        ),
      ),
      body: _buildBody(hasRemoteUrl: hasRemoteUrl),
      bottomNavigationBar: _totalPages > 1
          ? SafeArea(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    top: BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton.icon(
                      onPressed: _currentPage > 0
                          ? () => _goToPage(_currentPage - 1)
                          : null,
                      icon: const Icon(Icons.chevron_left_rounded),
                      label: const Text(
                        'Sebelumnya',
                        style: TextStyle(fontFamily: 'poppins', fontSize: 13),
                      ),
                    ),
                    Text(
                      'Halaman ${_currentPage + 1} dari $_totalPages',
                      style: TextStyle(
                        fontFamily: 'poppins',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: blackColor,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _currentPage < _totalPages - 1
                          ? () => _goToPage(_currentPage + 1)
                          : null,
                      label: const Text(
                        'Berikutnya',
                        style: TextStyle(fontFamily: 'poppins', fontSize: 13),
                      ),
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildBody({required bool hasRemoteUrl}) {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: darkMaroon),
            const SizedBox(height: 14),
            Text(
              'Memuat pratinjau dokumen PDF...',
              style: TextStyle(
                fontFamily: 'poppins',
                fontSize: 13,
                color: greyColor,
              ),
            ),
          ],
        ),
      );
    }

    if (_errorMessage != null || _resolvedPath == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: dangerColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.picture_as_pdf_outlined,
                  size: 40,
                  color: dangerColor,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _errorMessage ?? 'Dokumen PDF tidak dapat ditampilkan.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'poppins',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: blackColor,
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: _preparePdf,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text(
                      'Coba Lagi',
                      style: TextStyle(fontFamily: 'poppins'),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: darkMaroon,
                      side: BorderSide(color: darkMaroon),
                    ),
                  ),
                  if (hasRemoteUrl)
                    ElevatedButton.icon(
                      onPressed: _openExternally,
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                      label: const Text(
                        'Buka di Aplikasi Lain',
                        style: TextStyle(fontFamily: 'poppins'),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: darkMaroon,
                        foregroundColor: Colors.white,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    if (widget.pdfViewerBuilder != null) {
      return widget.pdfViewerBuilder!(
        context,
        _resolvedPath!,
        (total) {
          if (!mounted) return;
          setState(() {
            _totalPages = total;
          });
        },
        (page, total) {
          if (!mounted) return;
          setState(() {
            _currentPage = page;
            _totalPages = total;
          });
        },
      );
    }

    if (!_isNativePdfSupported) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.picture_as_pdf_rounded,
                size: 52,
                color: darkMaroon,
              ),
              const SizedBox(height: 14),
              Text(
                'Berkas PDF valid (${CvValidator.formatFileSize(_fileSizeBytes)})',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'poppins',
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: blackColor,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Pratinjau PDF di dalam aplikasi tersedia pada perangkat Android dan iOS.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'poppins',
                  fontSize: 13,
                  color: greyColor,
                ),
              ),
              if (hasRemoteUrl) ...[
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: _openExternally,
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: const Text(
                    'Buka di Browser / Viewer',
                    style: TextStyle(fontFamily: 'poppins'),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: darkMaroon,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return PDFView(
      filePath: _resolvedPath,
      enableSwipe: true,
      swipeHorizontal: false,
      autoSpacing: true,
      pageFling: true,
      pageSnap: true,
      fitPolicy: FitPolicy.BOTH,
      onRender: (int? pages) {
        if (!mounted || pages == null) return;
        setState(() {
          _totalPages = pages;
        });
      },
      onViewCreated: (PDFViewController controller) {
        _pdfController = controller;
      },
      onPageChanged: (int? page, int? total) {
        if (!mounted) return;
        setState(() {
          _currentPage = page ?? 0;
          if (total != null) _totalPages = total;
        });
      },
      onError: (dynamic error) {
        if (!mounted) return;
        setState(() {
          _errorMessage = 'Gagal merender dokumen PDF.';
        });
      },
      onPageError: (int? page, dynamic error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat halaman ${(page ?? 0) + 1}.')),
        );
      },
    );
  }
}
