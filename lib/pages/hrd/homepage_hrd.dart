part of '../page.dart';

class Homepagehrd extends StatefulWidget {
  const Homepagehrd({super.key});

  @override
  State<Homepagehrd> createState() => _HomepagehrdState();
}

class _HomepagehrdState extends State<Homepagehrd> {
  Map<String, dynamic>? user;
  bool isLoading = true;
  int activeJobsCount = 0;
  int totalApplicantsCount = 0;
  int pendingApplicantsCount = 0;

  @override
  void initState() {
    super.initState();
    initUser();
  }

  Future<void> initUser() async {
    try {
      final response = await meAPI().getUserProfile();
      if (response['status'] == true && response['data'] != null) {
        final userData = Map<String, dynamic>.from(response['data']);
        final int companyId = userData['id_perusahaan'] ?? 1;
        final jobs = await Postingpekerjaanapi().getPostPekerjaan(companyId);
        final applicants =
            await Postingpekerjaanapi().getPelamarByCompanyId(companyId);

        if (!mounted) return;
        setState(() {
          user = userData;
          activeJobsCount = jobs
              .where((j) =>
                  (j['status'] ?? 'tersedia').toString().toLowerCase() !=
                  'ditutup')
              .length;
          totalApplicantsCount = applicants.length;
          pendingApplicantsCount = applicants
              .where((a) =>
                  (a['status_lamaran'] ?? a['status'] ?? 'diproses')
                      .toString()
                      .toLowerCase() ==
                  'diproses')
              .length;
          isLoading = false;
        });
      } else {
        if (!mounted) return;
        setState(() {
          isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Anda belum login.')),
        );
        Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        backgroundColor: backgroundColor,
        body: Center(
          child: CircularProgressIndicator(color: darkMaroon),
        ),
      );
    }

    final String companyName =
        (user?['nama_perusahaan'] ?? 'Perusahaan Mitra').toString();
    final String companyAddress =
        (user?['alamat'] ?? 'Kawasan Industri').toString();

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: RefreshIndicator(
          color: darkMaroon,
          onRefresh: initUser,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [darkMaroon, const Color(0xFF5A1414)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: darkMaroon.withValues(alpha: 0.2),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Panel HRD Perusahaan",
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.8),
                                  fontFamily: 'poppins',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                companyName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontFamily: 'poppins',
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(
                                    Icons.location_on_outlined,
                                    size: 14,
                                    color: Colors.white.withValues(alpha: 0.8),
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      companyAddress,
                                      style: TextStyle(
                                        color:
                                            Colors.white.withValues(alpha: 0.8),
                                        fontFamily: 'poppins',
                                        fontSize: 11.5,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.4),
                              width: 2,
                            ),
                          ),
                          child: ClipOval(
                            child: buildSafeImage(
                              user?['profile_pict']?.toString(),
                              width: 58,
                              height: 58,
                              fit: BoxFit.cover,
                              fallback: Icon(
                                Icons.business_rounded,
                                size: 30,
                                color: darkMaroon,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildStatItem(
                              "$activeJobsCount",
                              "Lowongan Aktif",
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 28,
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                          Expanded(
                            child: _buildStatItem(
                              "$totalApplicantsCount",
                              "Total Pelamar",
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 28,
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                          Expanded(
                            child: _buildStatItem(
                              "$pendingApplicantsCount",
                              "Perlu Ditinjau",
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _buildActionCard(
                imagePath: 'assets/img/Image1.png',
                title: "Mencari kandidat yang tepat?",
                subtitle:
                    "Pasang lowongan baru dan jangkau tenaga kerja industri manufaktur sesuai kualifikasi pabrik Anda.",
                buttonLabel: "Unggah Lowongan",
                buttonIcon: Icons.add_box_rounded,
                targetTabIndex: 2,
              ),
              const SizedBox(height: 18),
              _buildActionCard(
                imagePath: 'assets/img/Image2.png',
                title: "Tinjau berkas pelamar masuk",
                subtitle:
                    "Periksa profil, pengalaman kerja, dan CV kandidat yang melamar ke perusahaan Anda.",
                buttonLabel: "Lihat Pelamar",
                buttonIcon: Icons.people_rounded,
                targetTabIndex: 1,
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'poppins',
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'poppins',
            fontSize: 11,
            color: Colors.white.withValues(alpha: 0.85),
          ),
        ),
      ],
    );
  }

  Widget _buildActionCard({
    required String imagePath,
    required String title,
    required String subtitle,
    required String buttonLabel,
    required IconData buttonIcon,
    required int targetTabIndex,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: Image.asset(
              imagePath,
              height: 170,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: blackColor,
                    fontFamily: 'poppins',
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontFamily: 'poppins',
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (_) => HRDnavbarComponent(
                            initialIndex: targetTabIndex,
                          ),
                        ),
                      );
                    },
                    icon: Icon(buttonIcon, size: 18),
                    label: Text(
                      buttonLabel,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'poppins',
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: darkMaroon,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
