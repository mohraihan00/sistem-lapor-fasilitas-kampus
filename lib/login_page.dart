import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'main.dart' show kUnilaBlue, kUnilaBlueDark;
import 'home_page.dart';

/// URL simulasi halaman login SSO Unila.
const String kSsoLoginUrl = 'https://sso.unila.ac.id/login';

/// URL callback simulasi. Ketika WebView dialihkan ke URL yang diawali
/// prefix ini, aplikasi akan mengekstrak parameter `npm` dan `nama`.
/// Contoh URL lengkap:
/// https://wawai-app.local/callback?npm=2315061113&nama=Muhammad+Zachrie
const String kCallbackPrefix = 'https://wawai-app.local/callback';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [kUnilaBlue, kUnilaBlueDark],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo kampus.
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Image.asset(
                      'assets/images/logo_unila.png',
                      width: 96,
                      height: 96,
                      // Fallback bila aset logo belum ditambahkan.
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.account_balance,
                        size: 96,
                        color: kUnilaBlue,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    'Lapor Unila',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Sistem Pelaporan Kerusakan Fasilitas Kampus\nUniversitas Lampung',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 56),
                  // Tombol Login via SSO Unila.
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: kUnilaBlue,
                        minimumSize: const Size.fromHeight(54),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.login),
                      label: const Text(
                        'Login via SSO Unila',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      onPressed: () => _openSsoWebView(context),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Gunakan akun SSO mahasiswa/staf Anda',
                    style: TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openSsoWebView(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SsoWebViewPage()),
    );
  }
}

/// Halaman WebView untuk proses login SSO.
class SsoWebViewPage extends StatefulWidget {
  const SsoWebViewPage({super.key});

  @override
  State<SsoWebViewPage> createState() => _SsoWebViewPageState();
}

class _SsoWebViewPageState extends State<SsoWebViewPage> {
  late final WebViewController _controller;
  bool _isLoading = true;
  bool _handled = false; // mencegah callback diproses dua kali

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            // Tangani callback sedini mungkin.
            _maybeHandleCallback(url);
          },
          onPageFinished: (url) {
            if (mounted) setState(() => _isLoading = false);
          },
          onNavigationRequest: (request) {
            // Cegat permintaan navigasi ke URL callback.
            if (request.url.startsWith(kCallbackPrefix)) {
              _maybeHandleCallback(request.url);
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(kSsoLoginUrl));
  }

  /// Ekstrak `npm` & `nama` dari URL callback, simpan ke SharedPreferences,
  /// lalu masuk ke Halaman Utama.
  Future<void> _maybeHandleCallback(String url) async {
    if (_handled || !url.startsWith(kCallbackPrefix)) return;

    final uri = Uri.parse(url);
    final String? npm = uri.queryParameters['npm'];
    final String? nama = uri.queryParameters['nama'];

    if (npm == null || npm.isEmpty) return;
    _handled = true;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('npm', npm);
    await prefs.setString('nama', nama ?? '');

    if (!mounted) return;
    // Bersihkan stack dan masuk ke Halaman Utama.
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const HomePage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Login SSO Unila')),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }
}
