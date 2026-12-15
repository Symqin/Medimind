import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/medimind_theme.dart';

/// Label status berbentuk kapsul: ikon + teks status persis seperti di firmware.
///
/// Status tidak pernah dibedakan hanya dengan warna; teksnya selalu tampil.
class StatusBadge extends StatelessWidget {
  const StatusBadge._({
    required this.label,
    required this.icon,
    this.status,
    this.hasil,
    this.compact = false,
  });

  factory StatusBadge.sekat(StatusSekat status, {bool compact = false}) {
    return StatusBadge._(
      label: status.label,
      icon: ikonUntukStatus(status),
      status: status,
      compact: compact,
    );
  }

  /// Dosis yang jadwalnya baru dibuat setelah jendela hari ini lewat: belum dinilai hari ini.
  factory StatusBadge.berlakuBesok({bool compact = false}) {
    return StatusBadge._(
      label: 'Mulai besok',
      icon: Icons.event_repeat_rounded,
      status: StatusSekat.menunggu,
      compact: compact,
    );
  }

  factory StatusBadge.hasil(HasilRiwayat hasil, {bool compact = false}) {
    return StatusBadge._(
      label: hasil.label,
      icon: ikonUntukHasil(hasil),
      hasil: hasil,
      compact: compact,
    );
  }

  final String label;
  final IconData icon;
  final StatusSekat? status;
  final HasilRiwayat? hasil;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final mm = context.mm;
    final pair = status != null
        ? mm.untukStatus(status!)
        : mm.untukHasil(hasil ?? HasilRiwayat.terlewat);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: pair.container,
        borderRadius: BorderRadius.circular(MediMindRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 14 : 16, color: pair.foreground),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: pair.foreground,
                  fontWeight: FontWeight.w700,
                  fontSize: compact ? 12 : 13,
                ),
          ),
        ],
      ),
    );
  }
}

IconData ikonUntukStatus(StatusSekat status) {
  switch (status) {
    case StatusSekat.menunggu:
      return Icons.schedule_rounded;
    case StatusSekat.waktunyaMinum:
      return Icons.notifications_active_rounded;
    case StatusSekat.tepatWaktu:
      return Icons.check_circle_rounded;
    case StatusSekat.terlambat:
      return Icons.timelapse_rounded;
    case StatusSekat.terlewat:
      return Icons.cancel_rounded;
  }
}

IconData ikonUntukHasil(HasilRiwayat hasil) {
  switch (hasil) {
    case HasilRiwayat.tepat:
      return Icons.check_circle_rounded;
    case HasilRiwayat.terlambat:
      return Icons.timelapse_rounded;
    case HasilRiwayat.terlewat:
      return Icons.cancel_rounded;
  }
}

/// Ikon identitas sekat (sama di semua layar): matahari terbit, matahari, bulan.
IconData ikonUntukSekat(Sekat sekat) {
  switch (sekat) {
    case Sekat.pagi:
      return Icons.wb_twilight_rounded;
    case Sekat.siang:
      return Icons.wb_sunny_rounded;
    case Sekat.malam:
      return Icons.bedtime_rounded;
  }
}
