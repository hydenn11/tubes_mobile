import 'package:flutter/material.dart';
import 'package:rekanpabrik/api/perusahaan_api.dart';
import 'package:rekanpabrik/models/perusahaan.dart';
import 'package:rekanpabrik/pages/page.dart';
import 'package:rekanpabrik/shared/shared.dart';

class searchBarCariPabrik extends StatefulWidget {
  const searchBarCariPabrik({super.key});

  @override
  State<searchBarCariPabrik> createState() => _searchBarCariPabrik();
}

class _searchBarCariPabrik extends State<searchBarCariPabrik> {
  final TextEditingController _searchController = TextEditingController();
  String query = '';
  List<Perusahaan> results = [];
  List<Perusahaan> allresults = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchPerusahaan();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchPerusahaan() async {
    try {
      final pekerjaanData = await PerusahaanAPI().getAllPerusahaan();
      if (!mounted) return;
      setState(() {
        allresults =
            pekerjaanData.map((job) => Perusahaan.fromJson(job)).toList();
        results = allresults;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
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
                      results = filterPerusahaan(query);
                    });
                  },
                  style: TextStyle(
                    fontFamily: 'poppins',
                    fontSize: 14,
                    color: blackColor,
                  ),
                  decoration: const InputDecoration(
                    hintText: "Cari nama pabrik atau kawasan...",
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
                      results = allresults;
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
        if (results.isEmpty)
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
                  Icons.domain_disabled_rounded,
                  size: 42,
                  color: Color(0xFF94A3B8),
                ),
                const SizedBox(height: 10),
                Text(
                  'Perusahaan Tidak Ditemukan',
                  style: TextStyle(
                    fontFamily: 'poppins',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: blackColor,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Coba cari dengan nama perusahaan atau lokasi kawasan lain.',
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
          ...results.map((company) {
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          DetailPerusahaan(companyId: company.idPerusahaan),
                    ),
                  );
                },
                leading: CircleAvatar(
                  backgroundColor: darkMaroon.withValues(alpha: 0.08),
                  child: Icon(Icons.factory_rounded, color: darkMaroon, size: 20),
                ),
                title: Text(
                  company.namaPerusahaan,
                  style: TextStyle(
                    fontFamily: 'poppins',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: blackColor,
                  ),
                ),
                subtitle: Text(
                  '${company.jumlahPostingan} Lowongan',
                  style: const TextStyle(
                    fontFamily: 'poppins',
                    fontSize: 12,
                    color: Color(0xFF64748B),
                  ),
                ),
                trailing: Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: darkMaroon,
                ),
              ),
            );
          }),
      ],
    );
  }

  List<Perusahaan> filterPerusahaan(String q) {
    final clean = q.trim().toLowerCase();
    if (clean.isEmpty) {
      return allresults;
    }

    return allresults.where((company) {
      final matchName = company.namaPerusahaan.toLowerCase().contains(clean);
      final matchAddr = (company.alamat ?? '').toLowerCase().contains(clean);
      return matchName || matchAddr;
    }).toList();
  }
}
