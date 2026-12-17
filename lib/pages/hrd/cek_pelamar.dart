part of '../page.dart';

class Cekpelamar extends StatefulWidget {
  const Cekpelamar({super.key});

  @override
  State<Cekpelamar> createState() => _CekpelamarState();
}

class _CekpelamarState extends State<Cekpelamar> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          children: [
            Text(
              "Daftar Pelamar",
              style: TextStyle(
                fontFamily: 'poppins',
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: blackColor,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              "Pantau berkas kandidat yang melamar ke perusahaan Anda dan perbarui status seleksi mereka.",
              style: TextStyle(
                fontFamily: 'poppins',
                fontSize: 13,
                color: Color(0xFF64748B),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            const SearchBarPelamarPekerjaan(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
