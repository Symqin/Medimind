import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/medimind_theme.dart';

/// Lencana status berwarna adaptif (Mode Terang & Gelap) untuk [StatusSekat] dan [HasilRiwayat].
class StatusBadge extends StatelessWidget {
  const StatusBadge._({
    required this.label,
    required this.icon,
    this.status,
    this.hasil,
  });

  factory StatusBadge.sekat(StatusSekat status) {
    return StatusBadge._(
      label: status.label,
      icon: _iconForStatus(status),
      status: status,
    );
  }

  factory StatusBadge.hasil(HasilRiwayat hasil) {
    return StatusBadge._(
      label: hasil.label,
      icon: _iconForHasil(hasil),
      hasil: hasil,
    );
  }

  final String label;
  final IconData icon;
  final StatusSekat? status;
  final HasilRiwayat? hasil;

  static IconData _iconForStatus(StatusSekat status) {
    switch (status) {
      case StatusSekat.menunggu:
        return Icons.schedule_rounded;
      case StatusSekat.waktunyaMinum:
        return Icons.notifications_active_rounded;
      case StatusSekat.tepatWaktu:
        return Icons.check_circle_rounded;
      case StatusSekat.terlambat:
        return Icons.running_with_errors_rounded;
      case StatusSekat.terlewat:
        return Icons.cancel_rounded;
    }
  }

  static IconData _iconForHasil(HasilRiwayat hasil) {
    switch (hasil) {
      case HasilRiwayat.tepat:
        return Icons.check_circle_rounded;
      case HasilRiwayat.terlambat:
        return Icons.running_with_errors_rounded;
      case HasilRiwayat.terlewat:
        return Icons.cancel_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette =
        Theme.of(context).extension<MediMindColors>() ?? MediMindColors.light;
    final pair = status != null
        ? palette.untukStatus(status!)
        : palette.untukHasil(hasil ?? HasilRiwayat.terlewat);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: pair.container,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: pair.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: pair.foreground),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: pair.foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Ikon untuk masing-masing sekat (Pagi, Siang, Malam).
IconData ikonUntukSekat(Sekat sekat) {
  switch (sekat) {
    case Sekat.pagi:
      return Icons.wb_sunny_rounded;
    case Sekat.siang:
      return Icons.light_mode_rounded;
    case Sekat.malam:
      return Icons.nights_stay_rounded;
  }
}

/// Pasangan warna semantik untuk masing-masing sekat (adaptif Mode Terang & Gelap).
SemanticColorPair warnaSekat(BuildContext context, Sekat sekat) {
  final palette =
      Theme.of(context).extension<MediMindColors>() ?? MediMindColors.light;
  return palette.untukSekat(sekat);
}
