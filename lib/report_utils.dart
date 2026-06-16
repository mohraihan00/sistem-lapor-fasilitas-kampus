import 'package:cloud_firestore/cloud_firestore.dart';

/// Kata kunci yang dipakai untuk mendeteksi laporan terkait bencana banjir.
/// Pencocokan dilakukan case-insensitive pada deskripsi kerusakan.
const List<String> kFloodKeywords = <String>[
  'banjir',
  'genangan',
  'tergenang',
  'luapan',
  'meluap',
  'drainase',
  'saluran air',
  'got mampet',
  'rob',
  'kebanjiran',
];

/// Mengembalikan true bila deskripsi laporan mengindikasikan banjir/genangan.
bool isFloodRelated(String description) {
  final String text = description.toLowerCase();
  for (final String keyword in kFloodKeywords) {
    if (text.contains(keyword)) return true;
  }
  return false;
}

/// Model ringan untuk satu laporan agar lebih mudah diolah pada statistik
/// dan pencarian. Tidak mengubah struktur dokumen Firestore.
class Report {
  final String id;
  final String namaPelapor;
  final String npmPelapor;
  final String deskripsi;
  final String fotoUrl;
  final double? latitude;
  final double? longitude;
  final DateTime? waktu;

  const Report({
    required this.id,
    required this.namaPelapor,
    required this.npmPelapor,
    required this.deskripsi,
    required this.fotoUrl,
    required this.latitude,
    required this.longitude,
    required this.waktu,
  });

  bool get isFlood => isFloodRelated(deskripsi);

  bool get hasLocation => latitude != null && longitude != null;

  factory Report.fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final Map<String, dynamic> data = doc.data();
    final dynamic ts = data['timestamp'];
    return Report(
      id: doc.id,
      namaPelapor: (data['nama_pelapor'] ?? '-').toString(),
      npmPelapor: (data['npm_pelapor'] ?? '-').toString(),
      deskripsi: (data['deskripsi_kerusakan'] ?? '-').toString(),
      fotoUrl: (data['foto_url'] ?? '').toString(),
      latitude: (data['latitude'] as num?)?.toDouble(),
      longitude: (data['longitude'] as num?)?.toDouble(),
      waktu: ts is Timestamp ? ts.toDate() : null,
    );
  }
}

/// Ringkasan statistik laporan yang dihitung dari daftar [Report].
class ReportStats {
  final int total;
  final int hariIni;
  final int mingguIni;
  final int banjir;

  /// Jumlah laporan per hari untuk 7 hari terakhir (indeks 0 = 6 hari lalu,
  /// indeks 6 = hari ini). Dipakai untuk grafik batang mini.
  final List<int> per7Hari;

  const ReportStats({
    required this.total,
    required this.hariIni,
    required this.mingguIni,
    required this.banjir,
    required this.per7Hari,
  });

  factory ReportStats.fromReports(List<Report> reports) {
    final DateTime now = DateTime.now();
    final DateTime startOfToday = DateTime(now.year, now.month, now.day);
    final DateTime startOfWeek = startOfToday.subtract(const Duration(days: 6));

    int hariIni = 0;
    int mingguIni = 0;
    int banjir = 0;
    final List<int> per7Hari = List<int>.filled(7, 0);

    for (final Report r in reports) {
      if (r.isFlood) banjir++;
      final DateTime? w = r.waktu;
      if (w == null) continue;
      if (!w.isBefore(startOfToday)) hariIni++;
      if (!w.isBefore(startOfWeek)) {
        mingguIni++;
        final int dayIndex = DateTime(w.year, w.month, w.day)
            .difference(startOfWeek)
            .inDays;
        if (dayIndex >= 0 && dayIndex < 7) per7Hari[dayIndex]++;
      }
    }

    return ReportStats(
      total: reports.length,
      hariIni: hariIni,
      mingguIni: mingguIni,
      banjir: banjir,
      per7Hari: per7Hari,
    );
  }
}
