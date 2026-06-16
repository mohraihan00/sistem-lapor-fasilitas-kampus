import 'dart:io';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'login_page.dart';
import 'admin_dashboard.dart';
import 'flood_search.dart';
import 'ui_widgets.dart';
import 'main.dart' show kUnilaBlue, kUnilaBlueDark;

/// Halaman Utama / Form Pelaporan untuk mahasiswa.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController _deskripsiController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  File? _foto;
  bool _isLoading = false;

  String _npm = '';
  String _nama = '';

  @override
  void initState() {
    super.initState();
    _loadSession();
  }

  Future<void> _loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _npm = prefs.getString('npm') ?? '';
      _nama = prefs.getString('nama') ?? '';
    });
  }

  @override
  void dispose() {
    _deskripsiController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Ambil foto fasilitas via kamera.
  // ---------------------------------------------------------------------------
  Future<void> _ambilFoto() async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 70,
        maxWidth: 1280,
      );
      if (picked != null) {
        setState(() => _foto = File(picked.path));
      }
    } catch (e) {
      _showSnack('Gagal mengambil foto: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // Ambil koordinat GPS saat ini.
  // ---------------------------------------------------------------------------
  Future<Position> _ambilLokasi() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw 'Layanan lokasi (GPS) tidak aktif. Mohon aktifkan GPS.';
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw 'Izin lokasi ditolak.';
      }
    }
    if (permission == LocationPermission.deniedForever) {
      throw 'Izin lokasi ditolak permanen. Ubah di pengaturan aplikasi.';
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Kirim laporan: lokasi -> upload foto -> simpan Firestore.
  // ---------------------------------------------------------------------------
  Future<void> _kirimLaporan() async {
    if (_deskripsiController.text.trim().isEmpty) {
      _showSnack('Deskripsi kerusakan tidak boleh kosong.');
      return;
    }
    if (_foto == null) {
      _showSnack('Mohon ambil foto fasilitas terlebih dahulu.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      // a. (loading overlay sudah aktif via _isLoading)

      // b. Ambil koordinat GPS.
      final Position pos = await _ambilLokasi();

      // c. Upload foto ke Firebase Storage -> folder laporan_foto/.
      final String fileName =
          'laporan_foto/${DateTime.now().millisecondsSinceEpoch}_$_npm.jpg';
      final Reference ref = FirebaseStorage.instance.ref().child(fileName);
      final UploadTask uploadTask = ref.putFile(_foto!);
      final TaskSnapshot snapshot = await uploadTask;
      final String fotoUrl = await snapshot.ref.getDownloadURL();

      // d. Simpan ke Cloud Firestore koleksi 'reports'.
      await FirebaseFirestore.instance.collection('reports').add({
        'npm_pelapor': _npm,
        'nama_pelapor': _nama,
        'deskripsi_kerusakan': _deskripsiController.text.trim(),
        'foto_url': fotoUrl,
        'latitude': pos.latitude,
        'longitude': pos.longitude,
        'timestamp': FieldValue.serverTimestamp(),
      });

      // e. Tutup loading, kosongkan form, tampilkan konfirmasi.
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _foto = null;
        _deskripsiController.clear();
      });

      await showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          icon: const Icon(Icons.check_circle, color: Colors.green, size: 48),
          title: const Text('Laporan Berhasil Dikirim!'),
          content: const Text(
              'Terima kasih, laporan kerusakan Anda telah kami terima.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showSnack('Gagal mengirim laporan: $e');
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Form Pelaporan'),
        flexibleSpace: const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [kUnilaBlue, kUnilaBlueDark],
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Pencarian Lokasi Banjir',
            icon: const Icon(Icons.water_drop_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const FloodSearchPage()),
            ),
          ),
          IconButton(
            tooltip: 'Dashboard Admin',
            icon: const Icon(Icons.dashboard_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AdminDashboard()),
            ),
          ),
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Kartu identitas pelapor (header gradien).
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [kUnilaBlue, kUnilaBlueDark],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        radius: 26,
                        backgroundColor: Colors.white,
                        child: Icon(Icons.person, color: kUnilaBlue, size: 28),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Halo,',
                              style: TextStyle(
                                  color: Colors.white70, fontSize: 13),
                            ),
                            Text(
                              _nama.isEmpty ? 'Mahasiswa' : _nama,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'NPM: $_npm',
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 12.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                const SectionHeader(
                  icon: Icons.description_outlined,
                  title: 'Deskripsi Kerusakan',
                  subtitle: 'Jelaskan kerusakan fasilitas sedetail mungkin',
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _deskripsiController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    hintText:
                        'Contoh: AC ruang kuliah Gedung A lantai 2 tidak dingin...',
                  ),
                ),
                const SizedBox(height: 24),

                const SectionHeader(
                  icon: Icons.photo_camera_outlined,
                  title: 'Foto Fasilitas',
                  subtitle: 'Lampirkan foto kondisi fasilitas',
                ),
                const SizedBox(height: 12),

                // Preview foto (kotak sedang) bila sudah ada.
                if (_foto != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      _foto!,
                      width: 200,
                      height: 200,
                      fit: BoxFit.cover,
                    ),
                  ),
                if (_foto != null) const SizedBox(height: 12),

                OutlinedButton.icon(
                  onPressed: _ambilFoto,
                  icon: const Icon(Icons.camera_alt),
                  label: Text(
                      _foto == null ? 'Ambil Foto Fasilitas' : 'Ganti Foto'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 32),

                FilledButton.icon(
                  onPressed: _isLoading ? null : _kirimLaporan,
                  icon: const Icon(Icons.send),
                  label: const Text('Kirim Laporan'),
                ),
              ],
            ),
          ),

          // Loading overlay.
          if (_isLoading)
            Container(
              color: Colors.black54,
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Colors.white),
                    SizedBox(height: 16),
                    Text('Mengirim laporan...',
                        style: TextStyle(color: Colors.white)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
