import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/app_controller.dart';
import '../services/statistics_calculator.dart';
import '../theme/medimind_theme.dart';
import '../widgets/status_badge.dart';

/// Layar 6: Statistik kepatuhan (perhitungan deterministik, bukan AI).
class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  RentangStatistik _rentang = RentangStatistik.mingguan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final palette =
        theme.extension<MediMindColors>() ?? MediMindColors.light;
    final riwayat = widget.controller.device?.riwayat ?? const [];
    final stats = StatistikCalculator.hitung(riwayat, _rentang);

    return Scaffold(
      appBar: AppBar(title: const Text('Statistik Kepatuhan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          SegmentedButton<RentangStatistik>(
            segments: const [
              ButtonSegment(
                value: RentangStatistik.mingguan,
                label: Text('Mingguan (7 Hari)'),
              ),
              ButtonSegment(
                value: RentangStatistik.bulanan,
                label: Text('Bulanan (30 Hari)'),
              ),
            ],
            selected: {_rentang},
            onSelectionChanged: (values) {
              setState(() => _rentang = values.first);
            },
          ),
          const SizedBox(height: 16),
          _buildPrimaryComplianceCard(context, stats, palette),
          const SizedBox(height: 12),
          _buildSignalStrip(context, stats, palette),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kepatuhan per Sekat (%)',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Persentase dosis tepat waktu dan terlambat yang tetap diminum.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 210,
                    child: BarChart(
                      BarChartData(
                        maxY: 100,
                        minY: 0,
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          horizontalInterval: 25,
                          getDrawingHorizontalLine: (_) => FlLine(
                            color: colors.outlineVariant.withValues(alpha: 0.5),
                            strokeWidth: 1,
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 40,
                              interval: 25,
                              getTitlesWidget: (value, meta) {
                                return SideTitleWidget(
                                  meta: meta,
                                  child: Text(
                                    '${value.toInt()}%',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: colors.onSurfaceVariant,
                                      fontFeatures: tabularFigures,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 30,
                              getTitlesWidget: (value, meta) {
                                final index = value.toInt();
                                if (index < 0 || index >= Sekat.values.length) {
                                  return const SizedBox.shrink();
                                }
                                return SideTitleWidget(
                                  meta: meta,
                                  child: Text(
                                    Sekat.values[index].label,
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        barGroups: [
                          for (final sekat in Sekat.values)
                            BarChartGroupData(
                              x: sekat.index,
                              barRods: [
                                BarChartRodData(
                                  toY: stats.kepatuhanPerSekat[sekat] ?? 0,
                                  width: 28,
                                  color: warnaSekat(context, sekat).foreground,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(8),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrimaryComplianceCard(
    BuildContext context,
    StatistikKepatuhan stats,
    MediMindColors palette,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final patuh = stats.jumlahTepat + stats.jumlahTerlambat;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '${stats.persentaseKepatuhan.toStringAsFixed(0)}%',
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colors.primary,
                    fontFeatures: tabularFigures,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tingkat Kepatuhan ${_rentang.label}',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '$patuh dari ${stats.totalJadwal} dosis diminum',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontFeatures: tabularFigures,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildBreakdownBar(context, stats, palette),
            const SizedBox(height: 12),
            Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                _LegendItem(
                  color: palette.tepatWaktu.foreground,
                  label: 'Tepat: ${stats.jumlahTepat}',
                ),
                _LegendItem(
                  color: palette.terlambat.foreground,
                  label: 'Terlambat: ${stats.jumlahTerlambat}',
                ),
                _LegendItem(
                  color: palette.terlewat.foreground,
                  label: 'Terlewat: ${stats.jumlahTerlewat}',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBreakdownBar(
    BuildContext context,
    StatistikKepatuhan stats,
    MediMindColors palette,
  ) {
    final colors = Theme.of(context).colorScheme;
    if (stats.totalJadwal == 0) {
      return Container(
        height: 10,
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(999),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: 10,
        child: Row(
          children: [
            if (stats.jumlahTepat > 0)
              Expanded(
                flex: stats.jumlahTepat,
                child: Container(color: palette.tepatWaktu.foreground),
              ),
            if (stats.jumlahTerlambat > 0)
              Expanded(
                flex: stats.jumlahTerlambat,
                child: Container(color: palette.terlambat.foreground),
              ),
            if (stats.jumlahTerlewat > 0)
              Expanded(
                flex: stats.jumlahTerlewat,
                child: Container(color: palette.terlewat.foreground),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSignalStrip(
    BuildContext context,
    StatistikKepatuhan stats,
    MediMindColors palette,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        child: IntrinsicHeight(
          child: Row(
            children: [
              Expanded(
                child: _SignalItem(
                  label: 'Tepat Waktu',
                  value: '${stats.persentaseTepatWaktu.toStringAsFixed(0)}%',
                  color: palette.tepatWaktu.foreground,
                ),
              ),
              const VerticalDivider(width: 1),
              Expanded(
                child: _SignalItem(
                  label: 'Rata-rata Telat',
                  value:
                      '${stats.rataRataKeterlambatanMenit.toStringAsFixed(0)} mnt',
                  color: palette.terlambat.foreground,
                ),
              ),
              const VerticalDivider(width: 1),
              Expanded(
                child: _SignalItem(
                  label: 'Streak',
                  value: '${stats.streakHari} hari',
                  color: palette.waktunyaMinum.foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w500,
            fontFeatures: tabularFigures,
          ),
        ),
      ],
    );
  }
}

class _SignalItem extends StatelessWidget {
  const _SignalItem({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: color,
            fontFeatures: tabularFigures,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
