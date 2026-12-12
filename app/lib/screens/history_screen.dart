import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/app_controller.dart';
import '../theme/medimind_theme.dart';
import '../utils/date_format_id.dart';
import '../widgets/status_badge.dart';

/// Layar 5: Riwayat kepatuhan minum obat yang dikelompokkan per hari.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  Sekat? _filterSekat;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final semuaRiwayat = widget.controller.device?.riwayat ?? const [];
    final terfilter = _filterSekat == null
        ? semuaRiwayat
        : semuaRiwayat.where((e) => e.sekat == _filterSekat).toList();

    final grouped = <String, List<EntriRiwayat>>{};
    for (final item in terfilter) {
      grouped.putIfAbsent(item.tanggal, () => []).add(item);
    }
    final tanggalKeys = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Minum Obat')),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Semua'),
                  selected: _filterSekat == null,
                  onSelected: (_) => setState(() => _filterSekat = null),
                ),
                const SizedBox(width: 8),
                for (final sekat in Sekat.values) ...[
                  FilterChip(
                    label: Text(sekat.label),
                    selected: _filterSekat == sekat,
                    onSelected: (_) => setState(() => _filterSekat = sekat),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          Expanded(
            child: tanggalKeys.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.history_toggle_off_rounded,
                            size: 52,
                            color: colors.outline,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Belum ada riwayat minum obat.',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: tanggalKeys.length,
                    itemBuilder: (context, index) {
                      final tanggal = tanggalKeys[index];
                      final items = grouped[tanggal]!;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: EdgeInsets.only(
                              top: index == 0 ? 8 : 20,
                              bottom: 8,
                            ),
                            child: Text(
                              formatTanggalLengkap(tanggal),
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colors.primary,
                              ),
                            ),
                          ),
                          Card(
                            child: Column(
                              children: [
                                for (var i = 0; i < items.length; i++) ...[
                                  if (i > 0)
                                    const Divider(height: 1, indent: 68),
                                  _buildEntryTile(context, items[i]),
                                ],
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEntryTile(BuildContext context, EntriRiwayat item) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final pair = warnaSekat(context, item.sekat);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: pair.container,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: pair.border),
        ),
        child: Icon(ikonUntukSekat(item.sekat), size: 20, color: pair.foreground),
      ),
      title: Text(
        'Sekat ${item.sekat.label}',
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        item.hasil == HasilRiwayat.terlewat
            ? 'Tidak dibuka hingga batas waktu'
            : 'Dibuka pukul ${item.jam} (${formatSelisihMenit(item.selisih, item.hasil)})',
        style: theme.textTheme.bodySmall?.copyWith(
          color: colors.onSurfaceVariant,
          fontFeatures: tabularFigures,
        ),
      ),
      trailing: StatusBadge.hasil(item.hasil),
    );
  }
}
