part of '../page.dart';

class Posthistory extends StatefulWidget {
  const Posthistory({super.key});

  @override
  State<Posthistory> createState() => _PosthistoryState();
}

class _PosthistoryState extends State<Posthistory> {
  final meAPI meapi = meAPI();
  final Postingpekerjaanapi postpekerjaanapi = Postingpekerjaanapi();
  Map<String, dynamic>? user;

  List<Map<String, dynamic>> resultsJob = [];
  String selectedFilter = 'Tanggal Terbaru';
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchPostPekerjaan();
  }

  bool _isJobOpen(dynamic status) {
    final s = (status ?? 'tersedia').toString().toLowerCase();
    return s == 'tersedia' || s == 'terbuka';
  }

  Future<void> initUser() async {
    final response = await meapi.getUserProfile();
    if (response['status'] == true && response['data'] != null) {
      user = Map<String, dynamic>.from(response['data']);
    }
  }

  Future<void> _fetchPostPekerjaan() async {
    if (!mounted) return;
    setState(() {
      isLoading = true;
    });

    await initUser();
    if (user == null || user!.isEmpty) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Anda belum masuk ke aplikasi.')),
      );
      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
      return;
    }

    try {
      final int companyId = user!['id_perusahaan'] ?? 1;
      final data = await postpekerjaanapi.getPostPekerjaan(companyId);

      if (!mounted) return;
      setState(() {
        resultsJob = List<Map<String, dynamic>>.from(data);
        _applySort();
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat riwayat lowongan: $e')),
      );
    }
  }

  void _applySort() {
    if (selectedFilter == 'Tanggal Terbaru') {
      resultsJob.sort(
        (a, b) => DateTime.parse(b['createdAt'])
            .compareTo(DateTime.parse(a['createdAt'])),
      );
    } else if (selectedFilter == 'Status Terbuka') {
      resultsJob.sort((a, b) {
        final aOpen = _isJobOpen(a['status']);
        final bOpen = _isJobOpen(b['status']);
        if (aOpen && !bOpen) return -1;
        if (!aOpen && bOpen) return 1;
        return 0;
      });
    } else if (selectedFilter == 'Status Berakhir') {
      resultsJob.sort((a, b) {
        final aClosed = !_isJobOpen(a['status']);
        final bClosed = !_isJobOpen(b['status']);
        if (aClosed && !bClosed) return -1;
        if (!aClosed && bClosed) return 1;
        return 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: RefreshIndicator(
          color: darkMaroon,
          onRefresh: _fetchPostPekerjaan,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            children: [
              Text(
                "Riwayat Lowongan",
                style: TextStyle(
                  fontFamily: 'poppins',
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: blackColor,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                "Kelola semua lowongan yang telah dipublikasikan perusahaan Anda, termasuk membuka atau menutup rekrutmen.",
                style: TextStyle(
                  fontFamily: 'poppins',
                  fontSize: 13,
                  color: Color(0xFF64748B),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "${resultsJob.length} Lowongan",
                    style: const TextStyle(
                      fontFamily: 'poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF475569),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedFilter,
                        icon: Icon(Icons.keyboard_arrow_down_rounded,
                            color: darkMaroon),
                        items: [
                          'Tanggal Terbaru',
                          'Status Terbuka',
                          'Status Berakhir',
                        ].map((String value) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(value),
                          );
                        }).toList(),
                        onChanged: (String? newValue) {
                          if (newValue != null) {
                            setState(() {
                              selectedFilter = newValue;
                              _applySort();
                            });
                          }
                        },
                        dropdownColor: Colors.white,
                        style: TextStyle(
                          fontFamily: 'poppins',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: blackColor,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (isLoading)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 48),
                  child: Center(
                    child: CircularProgressIndicator(color: darkMaroon),
                  ),
                )
              else if (resultsJob.isEmpty)
                Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.work_off_outlined,
                        size: 44,
                        color: Color(0xFF94A3B8),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        "Belum Ada Lowongan Dipasang",
                        style: TextStyle(
                          fontFamily: 'poppins',
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: blackColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        "Buka menu Pasang untuk menerbitkan lowongan pekerjaan pertama perusahaan Anda.",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'poppins',
                          fontSize: 12.5,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                )
              else
                ...resultsJob.map((job) {
                  final date = DateTime.tryParse(job['createdAt'] ?? '') ??
                      DateTime.now();
                  final formattedDate = DateFormat('dd-MM-yyyy').format(date);
                  final bool isOpen = _isJobOpen(job['status']);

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
                              builder: (context) => DetailPekerjaanHRD(
                                jobId: job['id_post_pekerjaan'],
                              ),
                            ),
                          );
                          _fetchPostPekerjaan();
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      (job['posisi'] ?? 'Lowongan').toString(),
                                      style: TextStyle(
                                        fontFamily: 'poppins',
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: blackColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: isOpen
                                          ? const Color(0xFFECFDF5)
                                          : const Color(0xFFFEF2F2),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      isOpen ? 'Aktif' : 'Ditutup',
                                      style: TextStyle(
                                        fontFamily: 'poppins',
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: isOpen
                                            ? const Color(0xFF047857)
                                            : const Color(0xFFB91C1C),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.location_on_outlined,
                                    size: 15,
                                    color: Color(0xFF64748B),
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      (job['lokasi'] ?? '-').toString(),
                                      style: const TextStyle(
                                        fontFamily: 'poppins',
                                        fontSize: 12.5,
                                        color: Color(0xFF64748B),
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Text(
                                    formattedDate,
                                    style: const TextStyle(
                                      fontFamily: 'poppins',
                                      fontSize: 11.5,
                                      color: Color(0xFF94A3B8),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
