part of '../page.dart';

class Postjob extends StatefulWidget {
  const Postjob({super.key});

  @override
  State<Postjob> createState() => _PostjobState();
}

class _PostjobState extends State<Postjob> {
  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();
  final TextEditingController posisiController = TextEditingController();
  final TextEditingController lokasiPekerjaanController =
      TextEditingController();
  final TextEditingController gajiController = TextEditingController();
  final TextEditingController jobDetailsController = TextEditingController();
  final TextEditingController requirementsController = TextEditingController();

  String _selectedTipe = 'Penuh Waktu';
  final List<String> _tipeOptions = ['Penuh Waktu', 'Kontrak', 'Proyek'];

  Map<String, dynamic>? user;
  bool isLoading = true;
  bool isSubmitting = false;
  String errorMessage = '';

  @override
  void initState() {
    super.initState();
    _initializeNotifications();
    _requestNotificationPermission();
    initUser();
  }

  @override
  void dispose() {
    posisiController.dispose();
    lokasiPekerjaanController.dispose();
    gajiController.dispose();
    jobDetailsController.dispose();
    requirementsController.dispose();
    super.dispose();
  }

  Future<void> initUser() async {
    final response = await meAPI().getUserProfile();

    if (response['status'] == true && response['data'] != null) {
      if (!mounted) return;
      setState(() {
        user = Map<String, dynamic>.from(response['data']);
        isLoading = false;
      });
    } else {
      if (!mounted) return;
      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Anda belum masuk ke akun perusahaan.')),
      );
    }
  }

  void _requestNotificationPermission() async {
    final bool? granted = await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    if (granted != null && !granted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Izin notifikasi ditolak oleh pengguna.')),
      );
    }
  }

  void _initializeNotifications() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings =
        InitializationSettings(
      android: initializationSettingsAndroid,
    );

    await flutterLocalNotificationsPlugin.initialize(initializationSettings);
  }

  void showJobPostedNotification(String posisi) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'job_channel',
      'Notifikasi Lowongan Pekerjaan',
      channelDescription: 'Notifikasi saat lowongan baru dipublikasikan',
      importance: Importance.high,
      priority: Priority.high,
      ticker: 'ticker',
    );

    const NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
    );

    await flutterLocalNotificationsPlugin.show(
      0,
      'Lowongan Pekerjaan Dipublikasikan',
      'Lowongan "$posisi" berhasil diterbitkan.',
      platformChannelSpecifics,
    );
  }

  Future<void> postJob() async {
    final posisi = posisiController.text.trim();
    final lokasi = lokasiPekerjaanController.text.trim();
    final gaji = gajiController.text.trim();
    final jobDetails = jobDetailsController.text.trim();
    final requirements = requirementsController.text.trim();

    setState(() {
      errorMessage = '';
    });

    if (posisi.isEmpty ||
        lokasi.isEmpty ||
        jobDetails.isEmpty ||
        requirements.isEmpty) {
      setState(() {
        errorMessage =
            'Posisi, lokasi, deskripsi pekerjaan, dan persyaratan wajib diisi.';
      });
      return;
    }

    setState(() {
      isSubmitting = true;
    });

    try {
      final int idPerusahaan = user?['id_perusahaan'] ?? 1;
      final bool status = await Postingpekerjaanapi().postingPekerjaann(
        idPerusahaan,
        posisi,
        lokasi,
        jobDetails,
        requirements,
        tipe: _selectedTipe,
        gaji: gaji.isNotEmpty ? gaji : 'Sesuai UMR/UMK',
      );

      if (!mounted) return;
      setState(() {
        isSubmitting = false;
      });

      if (status) {
        showJobPostedNotification(posisi);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: succesColor,
            content: Text(
              'Lowongan "$posisi" berhasil dipublikasikan!',
              style: const TextStyle(fontFamily: 'poppins'),
            ),
          ),
        );
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => const HRDnavbarComponent(initialIndex: 3),
          ),
          (route) => false,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal mempublikasikan lowongan.')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isSubmitting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error mempublikasikan lowongan: $e')),
      );
    }
  }

  bool cekDataPerusahaan() {
    if (user == null) return false;
    final about = (user!['about_me'] ?? '').toString().trim();
    final pict = (user!['profile_pict'] ?? '').toString().trim();
    final alamat = (user!['alamat'] ?? '').toString().trim();
    return about.isNotEmpty && pict.isNotEmpty && alamat.isNotEmpty;
  }

  InputDecoration _inputDeco({
    required String label,
    required String hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      alignLabelWithHint: true,
      hintStyle: const TextStyle(
        fontFamily: 'poppins',
        fontSize: 13,
        color: Color(0xFF94A3B8),
      ),
      labelStyle: const TextStyle(
        fontFamily: 'poppins',
        fontSize: 13,
        color: Color(0xFF64748B),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: darkMaroon, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: CircularProgressIndicator(color: darkMaroon),
        ),
      );
    }

    final bool isLengkap = cekDataPerusahaan();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: isLengkap
            ? ListView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                children: [
                  Text(
                    "Pasang Lowongan Baru",
                    style: TextStyle(
                      fontFamily: 'poppins',
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: blackColor,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    "Lengkapi rincian posisi, lokasi pabrik, dan kualifikasi agar kandidat yang melamar tepat sasaran.",
                    style: TextStyle(
                      fontFamily: 'poppins',
                      fontSize: 13,
                      color: Color(0xFF64748B),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 22),
                  TextField(
                    controller: posisiController,
                    style: const TextStyle(fontFamily: 'poppins', fontSize: 14),
                    decoration: _inputDeco(
                      label: 'Posisi Pekerjaan *',
                      hint: 'contoh: Operator Produksi CNC',
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: lokasiPekerjaanController,
                    style: const TextStyle(fontFamily: 'poppins', fontSize: 14),
                    decoration: _inputDeco(
                      label: 'Lokasi Penempatan *',
                      hint: 'contoh: Kawasan Industri GIIC Cikarang',
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedTipe,
                          decoration: _inputDeco(
                            label: 'Tipe Kerja',
                            hint: 'Pilih tipe',
                          ),
                          style: TextStyle(
                            fontFamily: 'poppins',
                            fontSize: 13.5,
                            color: blackColor,
                          ),
                          items: _tipeOptions.map((tipe) {
                            return DropdownMenuItem<String>(
                              value: tipe,
                              child: Text(tipe),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() {
                                _selectedTipe = val;
                              });
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: gajiController,
                          style: const TextStyle(
                              fontFamily: 'poppins', fontSize: 13.5),
                          decoration: _inputDeco(
                            label: 'Estimasi Gaji',
                            hint: 'Rp 5.2 - 6.5 Juta',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: jobDetailsController,
                    maxLines: 4,
                    style: const TextStyle(fontFamily: 'poppins', fontSize: 14),
                    decoration: _inputDeco(
                      label: 'Deskripsi Pekerjaan *',
                      hint:
                          'Jelaskan tugas harian, tanggung jawab, dan sistem kerja shift...',
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: requirementsController,
                    maxLines: 4,
                    style: const TextStyle(fontFamily: 'poppins', fontSize: 14),
                    decoration: _inputDeco(
                      label: 'Kualifikasi & Persyaratan *',
                      hint:
                          'Jelaskan pendidikan minimal, keahlian teknis, sertifikasi K3/SIO...',
                    ),
                  ),
                  if (errorMessage.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(Icons.error_outline_rounded,
                            size: 16, color: dangerColor),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            errorMessage,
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
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: isSubmitting ? null : postJob,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: darkMaroon,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Publikasikan Lowongan',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'poppins',
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              )
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.business_outlined,
                          size: 56, color: darkMaroon),
                      const SizedBox(height: 16),
                      Text(
                        "Profil Perusahaan Belum Lengkap",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'poppins',
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: blackColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        "Lengkapi alamat dan deskripsi perusahaan Anda terlebih dahulu sebelum memasang lowongan baru.",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'poppins',
                          fontSize: 13,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  const HRDnavbarComponent(initialIndex: 4),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: darkMaroon,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          "Lengkapi Profil Perusahaan",
                          style: TextStyle(
                            fontFamily: 'poppins',
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
