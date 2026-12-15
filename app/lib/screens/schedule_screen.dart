import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/app_controller.dart';
import '../theme/medimind_theme.dart';
import '../utils/date_format_id.dart';
import '../widgets/device_state_view.dart';
import '../widgets/mm_widgets.dart';
import '../widgets/status_badge.dart';

/// Layar 4: Atur jam minum obat per sekat (Pagi, Siang, Malam), 24 jam WIB.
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

  JadwalHarian get _jadwal =>
      _draft ?? widget.controller.device?.jadwal ?? JadwalHarian.defaultJadwal();

  TimeOfDay _parse(String hhMm) {
    final m = menitDariJam(hhMm);
    return TimeOfDay(hour: m ~/ 60, minute: m % 60);
  }

  Future<void> _pilihJam(Sekat sekat) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _parse(_jadwal[sekat]),
      helpText: 'Jam minum ${sekat.label}',
      cancelText: 'Batal',
      confirmText: 'Pilih',
      hourLabelText: 'Jam',
      minuteLabelText: 'Menit',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() {
      _draft = _jadwal.copyWithSekat(sekat, formatJamMenit(picked.hour, picked.minute));
      _dirty = true;
    });
  }

  void _batal() {
    setState(() {
      _draft = widget.controller.device?.jadwal;
      _dirty = false;
    });
  }

  Future<void> _simpan() async {
    final lama = widget.controller.device?.jadwal;
    final now = DateTime.now();
    final berubah = Sekat.values.where((s) => _jadwal[s] != lama?[s]).toList();
    final kini = now.hour * 60 + now.minute;
    // Jam sudah lewat dari jam sekarang: berlaku besok, catatan hari ini tetap.
    final lewat = berubah.where((s) => jamSudahLewat(_jadwal[s], now)).toList();
    // Berlaku hari ini padahal sudah tercatat: catatan hari ini dihapus.
    final dihapus = berubah
        .where((s) => _sudahTercatat(s) && !jamSudahLewat(_jadwal[s], now))
        .toList();
    // Jam sama dengan jam sekarang: kotak langsung berbunyi.
    final langsungBunyi =
        berubah.where((s) => menitDariJam(_jadwal[s]) == kini).toList();
    String gabung(List<Sekat> l) => l.map((s) => s.label).join(' dan ');
    final ok = await widget.controller.updateJadwal(_jadwal);
    if (!mounted) return;
    if (ok) setState(() => _dirty = false);
    final offline = !(widget.controller.device?.isOnlineSekarang() ?? false);
    final String pesan;
    if (!ok) {
      pesan = widget.controller.errorMessage ?? 'Jadwal gagal disimpan. Coba lagi.';
    } else if (offline) {
      pesan = 'Jadwal tersimpan. Kotak sedang offline, jadwal baru diterapkan saat kotak online lagi.';
    } else if (dihapus.isNotEmpty) {
      pesan = 'Jadwal tersimpan. Catatan hari ini untuk ${gabung(dihapus)} dihapus dan dihitung ulang dengan jam baru.';
    } else if (lewat.isNotEmpty) {
      pesan = 'Jadwal tersimpan. Jam ${gabung(lewat)} sudah lewat, jadi mulai berlaku besok.';
    } else if (langsungBunyi.isNotEmpty) {
      pesan = 'Jadwal tersimpan. Kotak langsung berbunyi untuk ${gabung(langsungBunyi)}.';
    } else {
      pesan = 'Jadwal tersimpan dan dikirim ke kotak';
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }

  bool _sudahTercatat(Sekat s) {
    final st = widget.controller.device?.status[s];
    return st != null && sudahTercatatHariIni(st);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final scheme = theme.colorScheme;
    final busy = widget.controller.isBusy;
    final jadwal = _jadwal;

    final belumSiap = tampilanKotakBelumSiap(context, widget.controller);
    if (belumSiap != null) return MMPage(title: 'Jadwal minum', children: [belumSiap]);

    return MMPage(
      title: 'Jadwal minum',
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
          child: Text(
            'Kotak membunyikan alarm pada jam ini setiap hari. Ketuk jam untuk mengubahnya.',
            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
        MMCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < Sekat.values.length; i++) ...[
                if (i > 0) const Divider(height: 1, indent: 74, endIndent: 20),
                _JadwalRow(
                  sekat: Sekat.values[i],
                  jam: jadwal[Sekat.values[i]],
                  berubah: _dirty &&
                      jadwal[Sekat.values[i]] !=
                          widget.controller.device?.jadwal[Sekat.values[i]],
                  sudahTercatat: _sudahTercatat(Sekat.values[i]),
                  onTap: busy ? null : () => _pilihJam(Sekat.values[i]),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: _dirty
              ? Column(
                  key: const ValueKey('dirty'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton.icon(
                      onPressed: busy ? null : _simpan,
                      icon: busy
                          ? SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: scheme.onPrimary,
                              ),
                            )
                          : const Icon(Icons.check_rounded),
                      label: const Text('Simpan jadwal'),
                    ),
                    const SizedBox(height: 4),
                    TextButton(
                      onPressed: busy ? null : _batal,
                      child: const Text('Batalkan perubahan'),
                    ),
                  ],
                )
              : Row(
                  key: const ValueKey('saved'),
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.cloud_done_outlined, size: 18, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 8),
                    Text('Jadwal sama dengan yang ada di kotak', style: text.bodySmall),
                  ],
                ),
        ),
        const SectionTitle('Cara kotak menilai'),
        MMCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Aturan(
                badge: StatusBadge.sekat(StatusSekat.tepatWaktu, compact: true),
                teks: 'Dibuka paling lambat 10 menit setelah jadwal, atau sampai 30 menit lebih awal.',
              ),
              _Aturan(
                badge: StatusBadge.sekat(StatusSekat.terlambat, compact: true),
                teks: 'Dibuka 10–30 menit setelah jadwal.',
              ),
              _Aturan(
                badge: StatusBadge.sekat(StatusSekat.terlewat, compact: true),
                teks: 'Tidak dibuka sampai 30 menit setelah jadwal.',
                last: true,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _JadwalRow extends StatelessWidget {
  const _JadwalRow({
    required this.sekat,
    required this.jam,
    required this.berubah,
    required this.onTap,
    this.sudahTercatat = false,
  });

  final Sekat sekat;
  final String jam;
  final bool berubah;
  final bool sudahTercatat;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final mm = context.mm;
    final m = menitDariJam(jam);
    // Jendela minum tidak melewati tengah malam (sama dengan firmware): dipotong di 00:00.
    String fmt(int menit) {
      final v = menit.clamp(0, 1440) % 1440;
      return formatJamMenit(v ~/ 60, v % 60);
    }

    return Semantics(
      button: true,
      label: 'Ubah jam ${sekat.label}, sekarang $jam',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(MediMindRadius.card),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Row(
            children: [
              SekatTile(sekat),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(sekat.label, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(
                      berubah
                          ? _keteranganPerubahan(jam, sudahTercatat)
                          : 'Jendela minum ${fmt(m - 30)}–${fmt(m + 30)}',
                      style: text.bodySmall?.copyWith(
                        fontFeatures: tabularFigures,
                        color: berubah ? scheme.primary : null,
                        fontWeight: berubah ? FontWeight.w600 : null,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
                decoration: BoxDecoration(
                  color: mm.sunken,
                  borderRadius: BorderRadius.circular(MediMindRadius.control),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      jam,
                      style: text.headlineSmall?.copyWith(fontFeatures: tabularFigures),
                    ),
                    const SizedBox(width: 6),
                    Icon(Icons.edit_rounded, size: 18, color: scheme.onSurfaceVariant),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Aturan extends StatelessWidget {
  const _Aturan({required this.badge, required this.teks, this.last = false});

  final Widget badge;
  final String teks;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          badge,
          const SizedBox(height: 6),
          Text(teks, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}

/// Keterangan jam yang belum disimpan, mengikuti aturan perubahan jadwal di kotak.
String _keteranganPerubahan(String jam, bool sudahTercatat) {
  final now = DateTime.now();
  if (jamSudahLewat(jam, now)) return 'Belum disimpan · jam sudah lewat, berlaku besok';
  if (sudahTercatat) return 'Belum disimpan · catatan hari ini akan dihapus';
  if (menitDariJam(jam) == now.hour * 60 + now.minute) {
    return 'Belum disimpan · kotak langsung berbunyi';
  }
  return 'Belum disimpan';
}
