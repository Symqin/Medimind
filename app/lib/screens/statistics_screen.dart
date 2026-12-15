import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/app_controller.dart';
import '../services/statistics_calculator.dart';
import '../theme/medimind_theme.dart';
import '../widgets/device_state_view.dart';
import '../widgets/mm_widgets.dart';

/// Layar 6: Statistik kepatuhan (perhitungan deterministik dari riwayat, bukan AI).
class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  RentangStatistik _rentang = RentangStatistik.mingguan;

  String _persen(double v) => '${v.toStringAsFixed(0)}%';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final scheme = theme.colorScheme;
    final mm = context.mm;
    final riwayat = widget.controller.device?.riwayat ?? const <EntriRiwayat>[];
    final st = StatistikCalculator.hitung(riwayat, _rentang);
    final patuh = st.jumlahTepat + st.jumlahTerlambat;
    final kosong = st.totalJadwal == 0;
    final rentangTeks = '${_rentang.jumlahHari} hari terakhir';

    final belumSiap = tampilanKotakBelumSiap(context, widget.controller);
    if (belumSiap != null) return MMPage(title: 'Statistik', children: [belumSiap]);

    return MMPage(
      title: 'Statistik',
      children: [
        SegmentedButton<RentangStatistik>(
          segments: const [
            ButtonSegment(value: RentangStatistik.mingguan, label: Text('7 hari')),
            ButtonSegment(value: RentangStatistik.bulanan, label: Text('30 hari')),
          ],
          selected: {_rentang},
          showSelectedIcon: false,
          onSelectionChanged: (v) => setState(() => _rentang = v.first),
        ),
        const SizedBox(height: 16),
        MMCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Kepatuhan', style: text.titleSmall?.copyWith(color: scheme.onSurfaceVariant)),
              const SizedBox(height: 4),
              Text(
                kosong ? '–' : _persen(st.persentaseKepatuhan),
                style: text.displayMedium?.copyWith(fontFeatures: tabularFigures),
              ),
              const SizedBox(height: 4),
              Text(
                kosong
                    ? 'Belum ada dosis tercatat dalam $rentangTeks.'
                    : '$patuh dari ${st.totalJadwal} dosis diminum dalam $rentangTeks.',
                style: text.bodyMedium?.copyWith(fontFeatures: tabularFigures),
              ),
              const SizedBox(height: 18),
              _BarKomposisi(stats: st),
              const SizedBox(height: 14),
              Wrap(
                spacing: 18,
                runSpacing: 8,
                children: [
                  _Legenda(warna: mm.tepatWaktu.solid, label: 'Tepat waktu', nilai: st.jumlahTepat),
                  _Legenda(warna: mm.terlambat.solid, label: 'Terlambat', nilai: st.jumlahTerlambat),
                  _Legenda(warna: mm.terlewat.solid, label: 'Terlewat', nilai: st.jumlahTerlewat),
                ],
              ),
            ],
          ),
        ),
        const SectionTitle('Rincian'),
        MMCard(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
          child: Column(
            children: [
              _Baris(label: 'Tepat waktu', nilai: kosong ? '–' : _persen(st.persentaseTepatWaktu)),
              const Divider(height: 1),
              _Baris(
                label: 'Rata-rata keterlambatan',
                nilai: '${st.rataRataKeterlambatanMenit.toStringAsFixed(0)} menit',
              ),
              const Divider(height: 1),
              _Baris(label: 'Dosis terlewat', nilai: '${st.jumlahTerlewat}'),
              const Divider(height: 1),
              _Baris(
                label: 'Hari beruntun tanpa terlewat',
                nilai: '${st.streakHari} hari',
              ),
            ],
          ),
        ),
        const SectionTitle('Kepatuhan per sekat'),
        MMCard(
          child: Column(
            children: [
              for (var i = 0; i < Sekat.values.length; i++) ...[
                if (i > 0) const SizedBox(height: 18),
                _SekatBar(
                  sekat: Sekat.values[i],
                  nilai: st.kepatuhanPerSekat[Sekat.values[i]] ?? 0,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            'Dihitung langsung dari riwayat kotak: kepatuhan = (tepat waktu + terlambat) ÷ total jadwal.',
            style: text.bodySmall,
          ),
        ),
      ],
    );
  }
}

class _BarKomposisi extends StatelessWidget {
  const _BarKomposisi({required this.stats});

  final StatistikKepatuhan stats;

  @override
  Widget build(BuildContext context) {
    final mm = context.mm;
    final bagian = [
      (stats.jumlahTepat, mm.tepatWaktu.solid),
      (stats.jumlahTerlambat, mm.terlambat.solid),
      (stats.jumlahTerlewat, mm.terlewat.solid),
    ].where((b) => b.$1 > 0).toList();

    return Semantics(
      excludeSemantics: true,
      child: SizedBox(
        height: 12,
        child: bagian.isEmpty
            ? DecoratedBox(
                decoration: BoxDecoration(
                  color: mm.sunken,
                  borderRadius: BorderRadius.circular(6),
                ),
              )
            : Row(
                children: [
                  for (var i = 0; i < bagian.length; i++) ...[
                    if (i > 0) const SizedBox(width: 3),
                    Expanded(
                      flex: bagian[i].$1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: bagian[i].$2,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

class _Legenda extends StatelessWidget {
  const _Legenda({required this.warna, required this.label, required this.nilai});

  final Color warna;
  final String label;
  final int nilai;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: warna, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 6),
        Text(label, style: text.bodySmall),
        const SizedBox(width: 6),
        Text('$nilai', style: text.labelLarge?.copyWith(fontFeatures: tabularFigures)),
      ],
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris({required this.label, required this.nilai});

  final String label;
  final String nilai;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Expanded(child: Text(label, style: text.bodyLarge)),
          Text(nilai, style: text.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            fontFeatures: tabularFigures,
          )),
        ],
      ),
    );
  }
}

class _SekatBar extends StatelessWidget {
  const _SekatBar({required this.sekat, required this.nilai});

  final Sekat sekat;
  final double nilai;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final mm = context.mm;
    return Row(
      children: [
        SekatTile(sekat, size: 36),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text(sekat.label, style: text.titleSmall)),
                  Text(
                    '${nilai.toStringAsFixed(0)}%',
                    style: text.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: tabularFigures,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (nilai / 100).clamp(0, 1),
                  minHeight: 8,
                  color: mm.tepatWaktu.solid,
                  backgroundColor: mm.sunken,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
