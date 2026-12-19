import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:rekanpabrik/components/hrd_navbar_component.dart';
import 'package:rekanpabrik/components/navbar_component.dart';
import 'package:rekanpabrik/pages/page.dart';
import 'package:rekanpabrik/services/local_db_service.dart';
import 'package:rekanpabrik/services/supabase_service.dart';
import 'package:rekanpabrik/shared/shared.dart';
import 'package:intl/date_symbol_data_local.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await initializeDateFormatting('id_ID', null);

  try {
    await dotenv.load(fileName: ".env");
  } catch (_) {}

  LocalDatabaseService.ensurePlatformInitialized();
  await SupabaseService.instance.init();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        dragDevices: {
          PointerDeviceKind.touch,
          PointerDeviceKind.mouse,
          PointerDeviceKind.trackpad,
          PointerDeviceKind.stylus,
        },
      ),
      theme: ThemeData(
        fontFamily: GoogleFonts.poppins().fontFamily,
        textTheme: GoogleFonts.poppinsTextTheme(Theme.of(context).textTheme),
        canvasColor: Colors.white,
        primaryColor: primaryColor,
        appBarTheme: AppBarTheme(backgroundColor: primaryColor),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Colors.transparent,
          selectedItemColor: Colors.black,
          unselectedItemColor: Colors.white,
        ),
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const WellcomePage(),
        '/login': (context) => const login_page(),
        '/registerPelamar': (context) => const register_pelamar(),
        '/pagePelamar': (context) => const navbarComponent(),
        '/cariPabrik': (context) => const CariPabrik(),
        '/pageHRD': (context) => const HRDnavbarComponent(),
        '/cekPelamar': (context) => const Cekpelamar(),
      },
    );
  }
}
