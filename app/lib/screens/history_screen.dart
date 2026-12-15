import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/app_controller.dart';
import '../theme/medimind_theme.dart';
import '../utils/date_format_id.dart';
import '../widgets/device_state_view.dart';
import '../widgets/mm_widgets.dart';
import '../widgets/status_badge.dart';

/// Layar 5: Riwayat minum obat per hari, bisa disaring per sekat.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  Sekat? _filter;

  @override
  Widget build(BuildContext context) {
    final semua = widget.controller.device?.riwayat ?? const <EntriRiwayat>[];
    final perTanggal = <String, Map<Sekat, EntriRiwayat>>{};
    for (final e in semua) {
      perTanggal.putIfAbsent(e.tanggal, () => {})[e.sekat] = e;
    }
    final tanggal = perTanggal.keys
        .where((t) => _filter == null || perTanggal[t]!.containsKey(_filter))
        .toList()
      ..sort((a, b) => b.compareTo(a));

    final belumSiap = tampilanKotakBelumSiap(context, widget.controller);
    if (belumSiap != null) return MMPage(title: 'Riwayat', children: [belumSiap]);

    return MMPage(
      title: 'Riwayat',
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            children: [
              _FilterChip(
                label: 'Semua',
                selected: _filter == null,
                onTap: () => setState(() => _filter = null),
              ),
              for (final s in Sekat.values)
                _FilterChip(
                  label: s.label,
                  icon: ikonUntukSekat(s),
                  selected: _filter == s,
                  onTap: () => setState(() => _filter = s),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (tanggal.isEmpty)
          _Kosong(filter: _filter)
        else
          for (final t in tanggal) ...[
            _HariCard(
              tanggal: t,
              entri: perTanggal[t]!,
              filter: _filter,
            ),
            const SizedBox(height: 12),
          ],
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        avatar: icon == null
            ? null
            : Icon(icon, size: 18, color: selected ? scheme.surface : scheme.onSurfaceVariant),
        selected: selected,
        onSelected: (_) => onTap(),
        labelStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: selected ? scheme.surface : scheme.onSurface,
            ),
      ),
    );
  }
}

class _HariCard extends StatelessWidget {
  const _HariCard({required this.tanggal, required this.entri, this.filter});

  final String tanggal;
  final Map<Sekat, EntriRiwayat> entri;
  final Sekat? filter;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final mm = context.mm;
    final diminum = entri.values.where((e) => e.hasil != HasilRiwayat.terlewat).length;
    final tampil = Sekat.values
        .where((s) => entri.containsKey(s) && (filter == null || filter == s))
        .toList();
    final hariIni = tanggal == formatTanggalKey(DateTime.now());

    return MMCard(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hariIni ? 'Hari ini' : formatTanggalLengkap(tanggal),
                      style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      '$diminum dari ${entri.length} tercatat diminum',
                      style: text.bodySmall?.copyWith(fontFeatures: tabularFigures),
                    ),
                  ],
                ),
              ),
              Semantics(
                excludeSemantics: true,
                child: Row(
                  children: [
                    for (final s in Sekat.values)
                      Container(
                        margin: const EdgeInsets.only(left: 6),
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: entri[s] == null ? mm.card : mm.untukHasil(entri[s]!.hasil).solid,
                          border: Border.all(
                            color: entri[s] == null ? mm.menunggu.solid : mm.untukHasil(entri[s]!.hasil).solid,
                            width: 2,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < tampil.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 50),
            _EntriRow(entri: entri[tampil[i]]!),
          ],
        ],
      ),
    );
  }
}

class _EntriRow extends StatelessWidget {
  const _EntriRow({required this.entri});

  final EntriRiwayat entri;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final String detail;
    if (entri.hasil == HasilRiwayat.terlewat) {
      detail = 'Tidak dibuka sampai batas waktu';
    } else {
      final s = formatSelisihMenit(entri.selisih, entri.hasil);
      detail =
          'Dibuka ${entri.jam} · ${s.startsWith('+') ? '${s.substring(1)} setelah jadwal' : s.toLowerCase()}';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          SekatTile(entri.sekat, size: 36),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entri.sekat.label, style: text.titleSmall),
                Text(detail, style: text.bodySmall?.copyWith(fontFeatures: tabularFigures)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          StatusBadge.hasil(entri.hasil, compact: true),
        ],
      ),
    );
  }
}

class _Kosong extends StatelessWidget {
  const _Kosong({this.filter});

  final Sekat? filter;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return MMCard(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
      child: Column(
        children: [
          Icon(Icons.event_note_rounded, size: 40, color: scheme.onSurfaceVariant),
          const SizedBox(height: 14),
          Text(
            filter == null ? 'Belum ada riwayat' : 'Belum ada riwayat sekat ${filter!.label}',
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'Setiap kali sekat dibuka, atau terlewat sampai 30 menit setelah jadwal, kotak mencatatnya di sini.',
            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
