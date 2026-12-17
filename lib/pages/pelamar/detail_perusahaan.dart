part of '../page.dart';

class DetailPerusahaan extends StatefulWidget {
  final int companyId;

  const DetailPerusahaan({super.key, required this.companyId});

  @override
  State<DetailPerusahaan> createState() => _DetailPerusahaanState();
}

class _DetailPerusahaanState extends State<DetailPerusahaan> {
  Map<String, dynamic>? company;
  List<Map<String, dynamic>> companyJobs = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchCompanyDetails();
  }

  Future<void> _fetchCompanyDetails() async {
    try {
      final details =
          await PerusahaanAPI().getPerusahaanByIDPerusahaan(widget.companyId);
      final jobs = await Postingpekerjaanapi().getPostPekerjaan(widget.companyId);
      if (!mounted) return;
      setState(() {
        company = details.isNotEmpty ? details.first : null;
        companyJobs = jobs
            .where((j) =>
                (j['status'] ?? 'tersedia').toString().toLowerCase() !=
                'ditutup')
            .toList();
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
      });
    }
  }

  Widget _buildCompanyLogo(String? path) {
    final Widget fallback = Icon(
      Icons.business_rounded,
      size: 44,
      color: darkMaroon,
    );
    if (path == null || path.trim().isEmpty) return fallback;
    final clean = path.trim();
    if (clean.startsWith('http://') || clean.startsWith('https://')) {
      return Image.network(
        clean,
        width: 96,
        height: 96,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      );
    }
    if (clean.startsWith('assets/')) {
      return Image.asset(
        clean,
        width: 96,
        height: 96,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      );
    }
    final file = File(clean);
    if (file.existsSync()) {
      return Image.file(
        file,
        width: 96,
        height: 96,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      );
    }
    return fallback;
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

    if (company == null) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: _buildAppBar(),
        body: Center(
          child: Text(
            "Data perusahaan tidak ditemukan.",
            style: TextStyle(
              fontFamily: 'poppins',
              fontSize: 14,
              color: greyColor,
            ),
          ),
        ),
      );
    }

    final String namaPerusahaan =
        (company!['nama_perusahaan'] ?? 'Perusahaan').toString();
    final String alamat =
        (company!['alamat'] ?? 'Kawasan Industri').toString();
    final String aboutMe =
        (company!['about_me'] ?? 'Perusahaan industri manufaktur.').toString();
    final int jumlahLowongan = companyJobs.isNotEmpty
        ? companyJobs.length
        : (company!['jumlah_posting'] as int? ?? 0);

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
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFF8FAFC),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: ClipOval(
                      child: _buildCompanyLogo(
                        company!['profile_pict']?.toString(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    namaPerusahaan,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'poppins',
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: blackColor,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 16,
                        color: Color(0xFF64748B),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          alamat,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'poppins',
                            fontSize: 13,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: darkMaroon.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$jumlahLowongan Lowongan Tersedia',
                      style: TextStyle(
                        fontFamily: 'poppins',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: darkMaroon,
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
              "Tentang Perusahaan",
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
                height: 1.55,
              ),
            ),
            if (companyJobs.isNotEmpty) ...[
              const SizedBox(height: 24),
              const Divider(color: Color(0xFFE2E8F0), height: 1),
              const SizedBox(height: 20),
              Text(
                "Lowongan Terbuka",
                style: TextStyle(
                  fontFamily: 'poppins',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: blackColor,
                ),
              ),
              const SizedBox(height: 12),
              ...companyJobs.map((job) {
                final int jobId = job['id_post_pekerjaan'] ?? 1;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: ListTile(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => detailPekerjaan(jobId: jobId),
                        ),
                      );
                    },
                    title: Text(
                      (job['posisi'] ?? 'Lowongan').toString(),
                      style: TextStyle(
                        fontFamily: 'poppins',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: blackColor,
                      ),
                    ),
                    subtitle: Text(
                      (job['lokasi'] ?? alamat).toString(),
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
        "Detail Perusahaan",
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
}
