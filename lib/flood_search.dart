import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import 'main.dart' show kFloodBlue, kFloodBlueDark;
import 'report_utils.dart';
import 'ui_widgets.dart';

/// Halaman Pencarian Lokasi Terkait Bencana Banjir.
///
/// Menampilkan laporan yang terindikasi banjir/genangan (berdasarkan kata
/// kunci pada deskripsi) lalu memungkinkan admin/mahasiswa menyaringnya
/// berdasarkan kata kunci lokasi/deskripsi. Tidak mengubah skema data:
/// hanya membaca koleksi `reports` yang sudah ada.
class FloodSearchPage extends StatefulWidget {
  const FloodSearchPage({super.key});

  @override
  State<FloodSearchPage> createState() => _FloodSearchPageState();
}

class _FloodSearchPageState extends State<FloodSearchPage> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Report> _filter(List<Report> all) {
    final List<Report> flood = all.where((Report r) => r.isFlood).toList();
    if (_query.trim().isEmpty) return flood;
    final String q = _query.toLowerCase().trim();
    return flood.where((Report r) {
      final String coord = r.hasLocation
          ? '${r.latitude},${r.longitude}'
          : '';
      return r.deskripsi.toLowerCase().contains(q) ||
          r.namaPelapor.toLowerCase().contains(q) ||
          coord.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final Stream<QuerySnapshot<Map<String, dynamic>>> reportsStream =
        FirebaseFirestore.instance
            .collection('reports')
            .orderBy('timestamp', descending: true)
            .snapshots();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pencarian Lokasi Banjir'),
        flexibleSpace: const _GradientBar(),
      ),
      body: Column(
        children: [
          // Bilah pencarian.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (String v) => setState(() => _query = v),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Cari lokasi / deskripsi / koordinat...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      ),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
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

                final List<Report> all = (snapshot.data?.docs ?? [])
                    .map((doc) => Report.fromDoc(doc))
                    .toList();
                final List<Report> results = _filter(all);

                if (results.isEmpty) {
                  return EmptyState(
                    icon: Icons.location_off_outlined,
                    title: _query.isEmpty
                        ? 'Belum ada laporan banjir'
                        : 'Tidak ada hasil untuk "$_query"',
                    message: _query.isEmpty
                        ? 'Laporan dengan indikasi banjir/genangan akan tampil di sini.'
                        : 'Coba kata kunci lain.',
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  itemCount: results.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _ResultBanner(count: results.length),
                      );
                    }
                    return _FloodResultCard(report: results[index - 1]);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultBanner extends StatelessWidget {
  final int count;
  const _ResultBanner({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: kFloodBlue.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.water_drop, color: kFloodBlue, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$count titik lokasi terkait banjir ditemukan',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: kFloodBlueDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FloodResultCard extends StatelessWidget {
  final Report report;
  const _FloodResultCard({required this.report});

  String get _coordText => report.hasLocation
      ? '${report.latitude!.toStringAsFixed(6)}, '
          '${report.longitude!.toStringAsFixed(6)}'
      : 'Koordinat tidak tersedia';

  @override
  Widget build(BuildContext context) {
    final String waktu = report.waktu == null
        ? '-'
        : DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(report.waktu!);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: kFloodBlue.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.flood, color: kFloodBlue, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    report.deskripsi,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.location_on, size: 16, color: Colors.grey.shade600),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    _coordText,
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade800),
                  ),
                ),
                if (report.hasLocation)
                  IconButton(
                    tooltip: 'Salin koordinat',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.copy, size: 18),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(
                        text: '${report.latitude},${report.longitude}',
                      ));
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(const SnackBar(
                          content: Text('Koordinat disalin'),
                          duration: Duration(seconds: 2),
                        ));
                    },
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.person_outline,
                    size: 16, color: Colors.grey.shade600),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    report.namaPelapor,
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                  ),
                ),
                Text(
                  waktu,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Gradien biru "air" untuk AppBar halaman banjir.
class _GradientBar extends StatelessWidget {
  const _GradientBar();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [kFloodBlue, kFloodBlueDark],
        ),
      ),
    );
  }
}
