import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

/// Halaman Dashboard Monitoring untuk Admin / Staf Kampus.
/// Menampilkan data koleksi 'reports' secara real-time menggunakan StreamBuilder.
class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final Stream<QuerySnapshot<Map<String, dynamic>>> reportsStream =
        FirebaseFirestore.instance
            .collection('reports')
            .orderBy('timestamp', descending: true)
            .snapshots();

    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard Monitoring')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: reportsStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Terjadi kesalahan: ${snapshot.error}'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(
              child: Text('Belum ada laporan masuk.'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data();
              return _ReportCard(data: data);
            },
          );
        },
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  final Map<String, dynamic> data;
  const _ReportCard({required this.data});

  String _formatTimestamp(dynamic ts) {
    if (ts is Timestamp) {
      return DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(ts.toDate());
    }
    return '-';
  }

  @override
  Widget build(BuildContext context) {
    final String nama = (data['nama_pelapor'] ?? '-').toString();
    final String npm = (data['npm_pelapor'] ?? '-').toString();
    final String deskripsi = (data['deskripsi_kerusakan'] ?? '-').toString();
    final String fotoUrl = (data['foto_url'] ?? '').toString();
    final double? lat = (data['latitude'] as num?)?.toDouble();
    final double? lng = (data['longitude'] as num?)?.toDouble();
    final String waktu = _formatTimestamp(data['timestamp']);

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: nama & NPM pelapor.
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person)),
            title: Text(nama, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('NPM: $npm'),
            trailing: Text(
              waktu,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),

          // Foto kerusakan.
          if (fotoUrl.isNotEmpty)
            Image.network(
              fotoUrl,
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
                // Deskripsi kerusakan.
                const Text('Deskripsi Kerusakan',
                    style: TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 4),
                Text(deskripsi),
                const SizedBox(height: 12),

                // Koordinat GPS.
                Row(
                  children: [
                    const Icon(Icons.location_on,
                        size: 18, color: Colors.redAccent),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        (lat != null && lng != null)
                            ? 'Lat: ${lat.toStringAsFixed(6)}, '
                                'Lng: ${lng.toStringAsFixed(6)}'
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
