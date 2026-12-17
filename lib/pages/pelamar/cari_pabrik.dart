part of '../page.dart';

class CariPabrik extends StatefulWidget {
  const CariPabrik({super.key});

  @override
  State<CariPabrik> createState() => _CariPabrik();
}

class _CariPabrik extends State<CariPabrik> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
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
          "Daftar Pabrik Mitra",
          style: TextStyle(
            fontFamily: 'poppins',
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: blackColor,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          children: [
            Text(
              "Temukan Perusahaan Terbaik",
              style: TextStyle(
                fontFamily: 'poppins',
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: blackColor,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              "Jelajahi profil perusahaan manufaktur dan kawasan industri terkemuka yang membuka peluang kerja di RekanPabrik.",
              style: TextStyle(
                fontFamily: 'poppins',
                fontSize: 13,
                color: Color(0xFF64748B),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            const searchBarCariPabrik(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
