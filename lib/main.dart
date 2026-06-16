import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'login_page.dart';
import 'home_page.dart';

// Jika Anda menjalankan `flutterfire configure`, import file berikut
// dan kirim `options: DefaultFirebaseOptions.currentPlatform` ke Firebase.initializeApp().
// import 'firebase_options.dart';

/// Warna korporat Universitas Lampung (biru).
const Color kUnilaBlue = Color(0xFF003D7C);
const Color kUnilaBlueDark = Color(0xFF002A56);
const Color kUnilaAccent = Color(0xFF1565C0);

/// Aksen emas Unila (dipakai pada metrik & highlight).
const Color kUnilaGold = Color(0xFFE9A400);

/// Palet biru "air" untuk fitur terkait bencana banjir.
const Color kFloodBlue = Color(0xFF0288D1);
const Color kFloodBlueDark = Color(0xFF01579B);

/// Latar lembut aplikasi.
const Color kScaffoldBg = Color(0xFFF4F6FB);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Data locale untuk format tanggal Bahasa Indonesia (DateFormat id_ID).
  await initializeDateFormatting('id_ID', null);

  // Inisialisasi Firebase.
  await Firebase.initializeApp(
    // options: DefaultFirebaseOptions.currentPlatform,
  );

  // Cek apakah sesi login (NPM) sudah tersimpan di SharedPreferences.
  final prefs = await SharedPreferences.getInstance();
  final String? npm = prefs.getString('npm');
  final bool isLoggedIn = npm != null && npm.isNotEmpty;

  runApp(MyApp(isLoggedIn: isLoggedIn));
}

class MyApp extends StatelessWidget {
  final bool isLoggedIn;
  const MyApp({super.key, required this.isLoggedIn});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lapor Unila',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: kUnilaBlue,
          primary: kUnilaBlue,
          secondary: kUnilaAccent,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: kScaffoldBg,
        appBarTheme: const AppBarTheme(
          backgroundColor: kUnilaBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.black.withValues(alpha: 0.05)),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: kUnilaBlue,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(52),
            textStyle: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w600,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: kUnilaBlue,
            side: const BorderSide(color: kUnilaBlue),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: kUnilaAccent, width: 1.6),
          ),
        ),
      ),
      // Bypass login: jika sesi sudah ada, langsung ke Halaman Utama.
      home: isLoggedIn ? const HomePage() : const LoginPage(),
    );
  }
}
