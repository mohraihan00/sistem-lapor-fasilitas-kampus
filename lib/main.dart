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
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F7FA),
        appBarTheme: const AppBarTheme(
          backgroundColor: kUnilaBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: kUnilaBlue,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          filled: true,
          fillColor: Colors.white,
        ),
      ),
      // Bypass login: jika sesi sudah ada, langsung ke Halaman Utama.
      home: isLoggedIn ? const HomePage() : const LoginPage(),
    );
  }
}
