import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/app_controller.dart';
import '../theme/medimind_theme.dart';
import '../utils/date_format_id.dart';
import '../widgets/status_badge.dart';

/// Layar 4: Atur jadwal minum obat per sekat (Pagi, Siang, Malam).
class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  JadwalHarian? _draft;
  bool _dirty = false;

  @override
  void didUpdateWidget(covariant ScheduleScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_dirty) {
      _draft = widget.controller.device?.jadwal;
    }
  }

  JadwalHarian get _currentJadwal {
    return _draft ??
        widget.controller.device?.jadwal ??
        JadwalHarian.defaultJadwal();
  }

  TimeOfDay _parseTimeOfDay(String hhMm) {
    final parts = hhMm.split(':');
    final h = parts.length == 2 ? (int.tryParse(parts[0]) ?? 7) : 7;
    final m = parts.length == 2 ? (int.tryParse(parts[1]) ?? 0) : 0;
    return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
  }

  Future<void> _pilihJam(Sekat sekat) async {
    final awal = _parseTimeOfDay(_currentJadwal[sekat]);
    final picked = await showTimePicker(
      context: context,
      initialTime: awal,
      helpText: 'Pilih Jam Sekat ${sekat.label}',
      cancelText: 'Batal',
      confirmText: 'Pilih',
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        );
      },
    );
    if (picked == null) return;
    final jamBaru = formatJamMenit(picked.hour, picked.minute);
    setState(() {
      _draft = _currentJadwal.copyWithSekat(sekat, jamBaru);
      _dirty = true;
    });
  }

  Future<void> _simpan() async {
    final ok = await widget.controller.updateJadwal(_currentJadwal);
    if (!mounted) return;
    if (ok) {
      setState(() => _dirty = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Jadwal berhasil disimpan')),
      );
    } else if (widget.controller.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.controller.errorMessage!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final jadwal = _currentJadwal;
    final busy = widget.controller.isBusy;

    return Scaffold(
      appBar: AppBar(title: const Text('Atur Jadwal')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Text(
            'Ketuk sekat untuk mengubah jam minum obat (WIB). '
            'Perubahan langsung dikirim ke kotak MediMind.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                for (var idx = 0; idx < Sekat.values.length; idx++) ...[
                  if (idx > 0) const Divider(height: 1, indent: 72),
                  _buildScheduleTile(context, Sekat.values[idx], jadwal, busy),
                ],
              ],
            ),
          ),
          if (_dirty) ...[
            const SizedBox(height: 12),
            Text(
              'Ada perubahan jadwal yang belum disimpan.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: busy ? null : _simpan,
            icon: busy
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colors.onPrimary,
                    ),
                  )
                : const Icon(Icons.save_rounded),
            label: const Text('Simpan Jadwal'),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleTile(
    BuildContext context,
    Sekat sekat,
    JadwalHarian jadwal,
    bool busy,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final pair = warnaSekat(context, sekat);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      minVerticalPadding: 10,
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: pair.container,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: pair.border),
        ),
        child: Icon(ikonUntukSekat(sekat), color: pair.foreground),
      ),
      title: Text(
        'Sekat ${sekat.label}',
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: const Text('Ketuk untuk ubah jam'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            jadwal[sekat],
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: colors.primary,
              fontFeatures: tabularFigures,
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.edit_outlined, size: 18, color: colors.onSurfaceVariant),
        ],
      ),
      onTap: busy ? null : () => _pilihJam(sekat),
    );
  }
}
