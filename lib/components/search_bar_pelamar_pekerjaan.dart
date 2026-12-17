import 'package:flutter/material.dart';
import 'package:rekanpabrik/api/me_api.dart';
import 'package:rekanpabrik/api/posting_pekerjaan_api.dart';
import 'package:rekanpabrik/models/data_pelamar_pekerjaan.dart';
import 'package:rekanpabrik/pages/hrd/detail_pelamar.dart';
import 'package:rekanpabrik/shared/shared.dart';
import 'package:rekanpabrik/utils/safe_image.dart';

class SearchBarPelamarPekerjaan extends StatefulWidget {
  const SearchBarPelamarPekerjaan({super.key});

  @override
  State<SearchBarPelamarPekerjaan> createState() =>
      _SearchBarPelamarPekerjaanState();
}

class _SearchBarPelamarPekerjaanState extends State<SearchBarPelamarPekerjaan> {
  final TextEditingController _searchController = TextEditingController();
  String query = '';
  List<pelamarPekerjaan> dataDitampilkan = [];
  List<Map<String, dynamic>> resultsPelamar = [];
  Map<String, dynamic>? user;
  bool _isLoading = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  pelamarPekerjaan _mapToModel(Map<String, dynamic> item) {
    final statusVal =
        (item['status_lamaran'] ?? item['status'] ?? 'diproses').toString();
    final posisiVal =
        (item['posisi_dilamar'] ?? item['posisi'] ?? 'Operator Produksi')
            .toString();
    final cvVal = (item['curriculum_vitae'] ?? item['link_cv'] ?? '').toString();

    return pelamarPekerjaan(
      namaPerusahaan: (item['nama_perusahaan'] ?? '').toString(),
      idPelamar: item['id_pelamar'] ?? 1,
      firstName: (item['first_name'] ?? '').toString(),
      lastName: (item['last_name'] ?? '').toString(),
      email: (item['email'] ?? '').toString(),
      linkCv: cvVal,
      fotoProfil: (item['profile_pict'] ?? '').toString(),
      id_lamaran_pekerjaan: item['id_lamaran_pekerjaan'] ?? 1,
      statusLamaran: statusVal,
      posisiDilamar: posisiVal,
    );
  }

  Future<void> _fetchData() async {
    try {
      final response = await meAPI().getUserProfile();
      if (response['status'] == true && response['data'] != null) {
        if (!mounted) return;
        user = Map<String, dynamic>.from(response['data']);
        await _fetchPelamar();
      } else {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _errorMessage = 'Anda belum masuk ke akun perusahaan.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Terjadi kesalahan: $e';
      });
    }
  }

  Future<void> _fetchPelamar() async {
    try {
      final int? companyId = user?['id_perusahaan'];
      if (companyId == null) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _errorMessage = 'ID perusahaan tidak ditemukan.';
        });
        return;
      }

      final data = await Postingpekerjaanapi().getPelamarByCompanyId(companyId);
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = '';
        resultsPelamar = data;
        dataDitampilkan = cariDataPelamar(query);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal mengambil data pelamar: $e';
      });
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
        return 'Diproses';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: CircularProgressIndicator(color: darkMaroon),
        ),
      );
    }

    if (_errorMessage.isNotEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          children: [
            Icon(Icons.error_outline_rounded, color: dangerColor, size: 36),
            const SizedBox(height: 8),
            Text(
              _errorMessage,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'poppins',
                color: dangerColor,
                fontSize: 13,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFCBD5E1), width: 1.2),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              Icon(Icons.search_rounded, color: darkMaroon, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) {
                    setState(() {
                      query = value;
                      dataDitampilkan = cariDataPelamar(value);
                    });
                  },
                  style: TextStyle(
                    fontFamily: 'poppins',
                    fontSize: 14,
                    color: blackColor,
                  ),
                  decoration: const InputDecoration(
                    hintText: "Cari nama pelamar atau posisi...",
                    hintStyle: TextStyle(
                      fontFamily: 'poppins',
                      fontSize: 13,
                      color: Color(0xFF94A3B8),
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              if (query.isNotEmpty)
                GestureDetector(
                  onTap: () {
                    _searchController.clear();
                    setState(() {
                      query = '';
                      dataDitampilkan = cariDataPelamar('');
                    });
                  },
                  child: const Icon(
                    Icons.cancel_rounded,
                    color: Color(0xFF94A3B8),
                    size: 18,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (resultsPelamar.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.inbox_outlined,
                  size: 42,
                  color: Color(0xFF94A3B8),
                ),
                const SizedBox(height: 10),
                Text(
                  'Belum Ada Pelamar Masuk',
                  style: TextStyle(
                    fontFamily: 'poppins',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: blackColor,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Kandidat yang melamar lowongan perusahaan Anda akan muncul di sini.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'poppins',
                    fontSize: 12,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          )
        else if (dataDitampilkan.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.search_off_rounded,
                  size: 42,
                  color: Color(0xFF94A3B8),
                ),
                const SizedBox(height: 10),
                Text(
                  'Pelamar Tidak Ditemukan',
                  style: TextStyle(
                    fontFamily: 'poppins',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: blackColor,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Coba gunakan kata kunci nama atau posisi yang berbeda.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'poppins',
                    fontSize: 12,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          )
        else
          ...dataDitampilkan.map((pelamar) {
            final fullName =
                '${pelamar.firstName} ${pelamar.lastName}'.trim();
            final avatarProvider = resolveSafeImageProvider(pelamar.fotoProfil);

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => Detailpelamar(
                          id_lamaran_perusahaan: pelamar.id_lamaran_pekerjaan,
                        ),
                      ),
                    );
                    _fetchPelamar();
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: const Color(0xFFF1F5F9),
                          backgroundImage: avatarProvider,
                          child: avatarProvider == null
                              ? Icon(
                                  Icons.person_rounded,
                                  color: darkMaroon,
                                  size: 24,
                                )
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                fullName.isNotEmpty ? fullName : 'Pelamar',
                                style: TextStyle(
                                  fontFamily: 'poppins',
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: blackColor,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                pelamar.posisiDilamar,
                                style: const TextStyle(
                                  fontFamily: 'poppins',
                                  fontSize: 12.5,
                                  color: Color(0xFF64748B),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: _statusBgColor(pelamar.statusLamaran),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _statusLabel(pelamar.statusLamaran),
                            style: TextStyle(
                              fontFamily: 'poppins',
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: _statusTextColor(pelamar.statusLamaran),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  List<pelamarPekerjaan> cariDataPelamar(String q) {
    final cleanQuery = q.trim().toLowerCase();
    if (cleanQuery.isEmpty) {
      return resultsPelamar.map(_mapToModel).toList();
    }

    return resultsPelamar.where((item) {
      final first = (item['first_name'] ?? '').toString().toLowerCase();
      final last = (item['last_name'] ?? '').toString().toLowerCase();
      final full = '$first $last';
      final posisi = (item['posisi_dilamar'] ?? item['posisi'] ?? '')
          .toString()
          .toLowerCase();
      return full.contains(cleanQuery) || posisi.contains(cleanQuery);
    }).map(_mapToModel).toList();
  }
}
