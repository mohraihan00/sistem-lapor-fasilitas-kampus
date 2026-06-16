import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'main.dart' show kUnilaBlue, kUnilaAccent, kUnilaGold, kFloodBlue;
import 'report_utils.dart';
import 'ui_widgets.dart';

/// Tampilan Dashboard Statistik: ringkasan metrik laporan, tren 7 hari,
/// dan sorotan laporan terkait banjir. Dihitung dari daftar [Report] yang
/// sudah dialirkan oleh StreamBuilder pada AdminDashboard (tanpa query baru).
class StatsView extends StatelessWidget {
  final List<Report> reports;

  const StatsView({super.key, required this.reports});

  @override
  Widget build(BuildContext context) {
    if (reports.isEmpty) {
      return const EmptyState(
        icon: Icons.insights_outlined,
        title: 'Belum ada data statistik',
        message: 'Statistik akan muncul setelah ada laporan masuk.',
      );
    }

    final ReportStats stats = ReportStats.fromReports(reports);
    final double floodPct =
        stats.total == 0 ? 0 : stats.banjir / stats.total * 100;

    // Label hari (Sen, Sel, ...) untuk 7 hari terakhir.
    final DateTime today = DateTime.now();
    final List<String> dayLabels = List<String>.generate(7, (int i) {
      final DateTime d = today.subtract(Duration(days: 6 - i));
      return DateFormat('E', 'id_ID').format(d);
    });

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Grid kartu metrik.
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.45,
          children: [
            StatCard(
              icon: Icons.summarize_outlined,
              label: 'Total Laporan',
              value: '${stats.total}',
              color: kUnilaBlue,
            ),
            StatCard(
              icon: Icons.today_outlined,
              label: 'Laporan Hari Ini',
              value: '${stats.hariIni}',
              color: kUnilaAccent,
            ),
            StatCard(
              icon: Icons.calendar_month_outlined,
              label: '7 Hari Terakhir',
              value: '${stats.mingguIni}',
              color: kUnilaGold,
            ),
            StatCard(
              icon: Icons.water_drop_outlined,
              label: 'Terkait Banjir',
              value: '${stats.banjir}',
              color: kFloodBlue,
            ),
          ],
        ),
        const SizedBox(height: 24),

        // Tren laporan 7 hari terakhir.
        _Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(
                icon: Icons.show_chart,
                title: 'Tren Laporan',
                subtitle: '7 hari terakhir',
              ),
              const SizedBox(height: 16),
              MiniBarChart(
                values: stats.per7Hari,
                labels: dayLabels,
                color: kUnilaAccent,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Sorotan banjir.
        _Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(
                icon: Icons.flood_outlined,
                title: 'Indikasi Bencana Banjir',
                subtitle: 'Berdasarkan kata kunci pada deskripsi laporan',
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: stats.total == 0 ? 0 : stats.banjir / stats.total,
                        minHeight: 12,
                        backgroundColor: kFloodBlue.withValues(alpha: 0.15),
                        valueColor:
                            const AlwaysStoppedAnimation<Color>(kFloodBlue),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${floodPct.toStringAsFixed(0)}%',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: kFloodBlue,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '${stats.banjir} dari ${stats.total} laporan terindikasi terkait '
                'genangan/banjir.',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Pembungkus kartu/panel putih dengan bayangan halus.
class _Panel extends StatelessWidget {
  final Widget child;
  const _Panel({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}
