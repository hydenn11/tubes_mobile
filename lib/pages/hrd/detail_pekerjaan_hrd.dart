part of '../page.dart';

class DetailPekerjaanHRD extends StatefulWidget {
  final int jobId;
  const DetailPekerjaanHRD({super.key, required this.jobId});

  @override
  State<DetailPekerjaanHRD> createState() => _DetailPekerjaanHRDState();
}

class _DetailPekerjaanHRDState extends State<DetailPekerjaanHRD> {
  final Postingpekerjaanapi postingpekerjaanapi = Postingpekerjaanapi();
  Map<String, dynamic>? selectedJob;
  bool isLoading = true;
  bool isChangingStatus = false;

  @override
  void initState() {
    super.initState();
    _fetchJobDetails();
  }

  Future<void> _fetchJobDetails() async {
    try {
      final List<Map<String, dynamic>> jobDetails =
          await postingpekerjaanapi.detailsJob(widget.jobId);
      if (!mounted) return;
      setState(() {
        selectedJob = jobDetails.isNotEmpty ? jobDetails.first : null;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> ubahStatus(int idPostPekerjaan, String status) async {
    setState(() {
      isChangingStatus = true;
    });

    final bool result =
        await postingpekerjaanapi.ubahStatusPekerjaann(idPostPekerjaan, status);

    if (!mounted) return;
    setState(() {
      isChangingStatus = false;
    });

    if (result) {
      final bool opened = status == 'tersedia' || status == 'terbuka';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: opened ? succesColor : dangerColor,
          content: Text(
            opened
                ? 'Lowongan pekerjaan dibuka kembali.'
                : 'Lowongan pekerjaan telah ditutup.',
            style: const TextStyle(fontFamily: 'poppins'),
          ),
        ),
      );
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal mengubah status lowongan.')),
      );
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

    if (selectedJob == null) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: _buildAppBar(),
        body: Center(
          child: Text(
            "Data lowongan tidak ditemukan.",
            style: TextStyle(
              fontFamily: 'poppins',
              fontSize: 14,
              color: greyColor,
            ),
          ),
        ),
      );
    }

    final String rawStatus =
        (selectedJob!['status'] ?? 'tersedia').toString().toLowerCase();
    final bool isOpen = rawStatus == 'terbuka' || rawStatus == 'tersedia';
    final String posisi = (selectedJob!['posisi'] ?? 'Lowongan').toString();
    final String lokasi = (selectedJob!['lokasi'] ?? '-').toString();
    final String? gaji = selectedJob!['gaji']?.toString();
    final String? tipe = selectedJob!['tipe']?.toString();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _buildAppBar(),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                children: [
                  Text(
                    posisi,
                    style: TextStyle(
                      fontFamily: 'poppins',
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: blackColor,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 16,
                        color: Color(0xFF64748B),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          lokasi,
                          style: const TextStyle(
                            fontFamily: 'poppins',
                            fontSize: 13,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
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
                          isOpen ? "Lowongan Aktif" : "Ditutup",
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
                  Text(
                    "Dipublikasikan: ${_formatTanggal(selectedJob!['createdAt'])}",
                    style: const TextStyle(
                      fontFamily: 'poppins',
                      fontSize: 12,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                  if (gaji != null || tipe != null) ...[
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (gaji != null && gaji.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(6),
                              border:
                                  Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Text(
                              gaji,
                              style: TextStyle(
                                fontFamily: 'poppins',
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: blackColor,
                              ),
                            ),
                          ),
                        if (tipe != null && tipe.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(6),
                              border:
                                  Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Text(
                              tipe,
                              style: TextStyle(
                                fontFamily: 'poppins',
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: blackColor,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 22),
                  const Divider(color: Color(0xFFE2E8F0), height: 1),
                  const SizedBox(height: 22),
                  Text(
                    "Deskripsi Pekerjaan",
                    style: TextStyle(
                      fontFamily: 'poppins',
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: blackColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    (selectedJob!['job_details'] ??
                            "Tidak ada deskripsi pekerjaan.")
                        .toString(),
                    style: const TextStyle(
                      fontFamily: 'poppins',
                      fontSize: 13.5,
                      color: Color(0xFF475569),
                      height: 1.55,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    "Persyaratan",
                    style: TextStyle(
                      fontFamily: 'poppins',
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: blackColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    (selectedJob!['requirements'] ?? "Tidak ada persyaratan.")
                        .toString(),
                    style: const TextStyle(
                      fontFamily: 'poppins',
                      fontSize: 13.5,
                      color: Color(0xFF475569),
                      height: 1.55,
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(color: Color(0xFFE2E8F0), width: 1),
                ),
              ),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: isChangingStatus
                      ? null
                      : () {
                          final int jobId = selectedJob!['id_post_pekerjaan'];
                          ubahStatus(jobId, isOpen ? 'ditutup' : 'tersedia');
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isOpen ? dangerColor : succesColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: isChangingStatus
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          isOpen
                              ? 'Tutup Lowongan Pekerjaan'
                              : 'Buka Kembali Lowongan',
                          style: const TextStyle(
                            fontFamily: 'poppins',
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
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
        "Detail Lowongan HRD",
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

  String _formatTanggal(dynamic createdAt) {
    final date =
        DateTime.tryParse(createdAt?.toString() ?? '') ?? DateTime.now();
    return DateFormat('dd MMM yyyy').format(date);
  }
}
