import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import 'main.dart' show kUnilaBlue, kUnilaBlueDark, kFloodBlue;
import 'report_utils.dart';
import 'stats_dashboard.dart';
import 'flood_search.dart';
import 'ui_widgets.dart';

/// Halaman Dashboard Monitoring untuk Admin / Staf Kampus.
///
/// Berisi dua tab:
///  - **Statistik**: ringkasan metrik & tren (fitur baru).
///  - **Daftar Laporan**: daftar laporan real-time (fungsi inti, tetap).
///
/// Keduanya memakai satu `StreamBuilder` atas koleksi `reports` agar tidak
/// menambah query baru ke Firestore.
class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final Stream<QuerySnapshot<Map<String, dynamic>>> reportsStream =
        FirebaseFirestore.instance
            .collection('reports')
            .orderBy('timestamp', descending: true)
            .snapshots();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Dashboard Monitoring'),
          flexibleSpace: const _GradientBar(),
          actions: [
            IconButton(
              tooltip: 'Pencarian Lokasi Banjir',
              icon: const Icon(Icons.water_drop_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const FloodSearchPage()),
              ),
            ),
          ],
          bottom: const TabBar(
            indicatorColor: Colors.white,
            indicatorWeight: 3,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: [
              Tab(icon: Icon(Icons.insights_outlined), text: 'Statistik'),
              Tab(icon: Icon(Icons.list_alt), text: 'Daftar Laporan'),
            ],
          ),
        ),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: reportsStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return EmptyState(
                icon: Icons.error_outline,
                title: 'Terjadi kesalahan',
                message: '${snapshot.error}',
              );
            }
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs =
                snapshot.data?.docs ?? [];
            final List<Report> reports =
                docs.map((doc) => Report.fromDoc(doc)).toList();

            return TabBarView(
              children: [
                StatsView(reports: reports),
                _ReportList(reports: reports),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Daftar laporan real-time (perilaku inti dipertahankan).
class _ReportList extends StatelessWidget {
  final List<Report> reports;
  const _ReportList({required this.reports});

  @override
  Widget build(BuildContext context) {
    if (reports.isEmpty) {
      return const EmptyState(
        icon: Icons.inbox_outlined,
        title: 'Belum ada laporan masuk',
        message: 'Laporan dari mahasiswa akan tampil di sini secara real-time.',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: reports.length,
      itemBuilder: (context, index) => _ReportCard(report: reports[index]),
    );
  }
}

class _ReportCard extends StatelessWidget {
  final Report report;
  const _ReportCard({required this.report});

  @override
  Widget build(BuildContext context) {
    final String waktu = report.waktu == null
        ? '-'
        : DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(report.waktu!);
    final bool isFlood = report.isFlood;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: nama & NPM pelapor.
          ListTile(
            leading: CircleAvatar(
              backgroundColor: kUnilaBlue.withValues(alpha: 0.12),
              child: const Icon(Icons.person, color: kUnilaBlue),
            ),
            title: Text(
              report.namaPelapor,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('NPM: ${report.npmPelapor}'),
            trailing: Text(
              waktu,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),

          // Foto kerusakan.
          if (report.fotoUrl.isNotEmpty)
            Image.network(
              report.fotoUrl,
              width: double.infinity,
              height: 200,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return const SizedBox(
                  height: 200,
                  child: Center(child: CircularProgressIndicator()),
                );
              },
              errorBuilder: (context, error, stackTrace) => const SizedBox(
                height: 200,
                child: Center(child: Icon(Icons.broken_image, size: 48)),
              ),
            ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Label kategori banjir (bila terindikasi).
                if (isFlood) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: kFloodBlue.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.water_drop, size: 14, color: kFloodBlue),
                        SizedBox(width: 4),
                        Text(
                          'Terkait Banjir',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: kFloodBlue,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // Deskripsi kerusakan.
                const Text('Deskripsi Kerusakan',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 4),
                Text(report.deskripsi),
                const SizedBox(height: 12),

                // Koordinat GPS.
                Row(
                  children: [
                    const Icon(Icons.location_on,
                        size: 18, color: Colors.redAccent),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        report.hasLocation
                            ? 'Lat: ${report.latitude!.toStringAsFixed(6)}, '
                                'Lng: ${report.longitude!.toStringAsFixed(6)}'
                            : 'Koordinat tidak tersedia',
                        style: const TextStyle(
                            fontSize: 13, color: Colors.black87),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Gradien biru korporat untuk AppBar dashboard.
class _GradientBar extends StatelessWidget {
  const _GradientBar();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [kUnilaBlue, kUnilaBlueDark],
        ),
      ),
    );
  }
}
