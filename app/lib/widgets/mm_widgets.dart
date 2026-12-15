import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/medimind_theme.dart';
import 'status_badge.dart';

/// Logo MediMind: kotak obat 3 sekat dengan satu tablet di tiap sekat.
class MediMindMark extends StatelessWidget {
  const MediMindMark({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    final mint = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF169A72)
        : const Color(0xFF0B7F5E);
    return Semantics(
      label: 'Logo MediMind',
      child: SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: mint,
            borderRadius: BorderRadius.circular(size * 0.3),
          ),
          child: CustomPaint(painter: _MarkPainter()),
        ),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 1024;
    final paint = Paint()..color = Colors.white;
    final w = 600 * s, h = 400 * s, st = 44 * s;
    final rect = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: w - st,
      height: h - st,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(74 * s)),
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = st,
    );
    paint.style = PaintingStyle.fill;
    final x0 = size.width / 2 - w / 2;
    final y0 = size.height / 2 - h / 2;
    for (final i in [1, 2]) {
      final x = x0 + w * i / 3;
      canvas.drawRect(Rect.fromLTWH(x - st / 2, y0, st, h), paint);
    }
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(
        Offset(x0 + w * (i + 0.5) / 3, size.height / 2),
        46 * s,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Kartu putih bersudut lembut dengan bayangan halus (garis tipis di Mode Gelap).
class MMCard extends StatelessWidget {
  const MMCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final mm = context.mm;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: color ?? mm.card,
        borderRadius: BorderRadius.circular(MediMindRadius.card),
        border: borderColor != null
            ? Border.all(color: borderColor!, width: 1.5)
            : (dark ? Border.all(color: mm.hairline) : null),
        boxShadow: dark
            ? null
            : [
                BoxShadow(
                  color: mm.cardShadow,
                  offset: const Offset(0, 2),
                  blurRadius: 14,
                ),
              ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Judul bagian: lebih banyak ruang di atas daripada di bawah.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing, this.first = false});

  final String text;
  final Widget? trailing;
  final bool first;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(4, first ? 4 : 28, 4, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Kerangka halaman tab: judul besar M3 yang mengecil saat digulir.
class MMPage extends StatelessWidget {
  const MMPage({
    super.key,
    required this.title,
    required this.children,
    this.actions,
  });

  final String title;
  final List<Widget> children;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            title: Text(title),
            actions: actions,
            backgroundColor: context.mm.ground,
            surfaceTintColor: Colors.transparent,
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            sliver: SliverList(delegate: SliverChildListDelegate(children)),
          ),
        ],
      ),
    );
  }
}

/// Ubin ikon sekat pada permukaan cekung.
class SekatTile extends StatelessWidget {
  const SekatTile(this.sekat, {super.key, this.size = 44});

  final Sekat sekat;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: context.mm.sunken,
        borderRadius: BorderRadius.circular(MediMindRadius.tile),
      ),
      child: Icon(
        ikonUntukSekat(sekat),
        size: size * 0.5,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}

/// Kotak catatan bertepi penuh: kesalahan, info, atau peringatan.
class NoteBox extends StatelessWidget {
  const NoteBox({
    super.key,
    required this.text,
    required this.icon,
    required this.pair,
  });

  factory NoteBox.error(BuildContext context, String text) => NoteBox(
        text: text,
        icon: Icons.error_outline_rounded,
        pair: context.mm.terlewat,
      );

  final String text;
  final IconData icon;
  final SemanticColorPair pair;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: pair.container,
        borderRadius: BorderRadius.circular(MediMindRadius.control),
        border: Border.all(color: pair.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: pair.foreground),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: pair.foreground,
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Menit sejak tengah malam dari teks "HH:MM".
int menitDariJam(String hhMm) {
  final parts = hhMm.split(':');
  if (parts.length != 2) return 0;
  final h = int.tryParse(parts[0]) ?? 0;
  final m = int.tryParse(parts[1]) ?? 0;
  return (h.clamp(0, 23) * 60 + m.clamp(0, 59));
}

/// Garis hari: satu garis 00:00–24:00 dengan jendela minum (±30 menit) dan
/// penanda status di jam jadwal tiap sekat. Versi [compact] dipakai di Riwayat.
class DayRail extends StatelessWidget {
  const DayRail({
    super.key,
    required this.jadwal,
    required this.statusOf,
    this.now,
    this.compact = false,
  });

  final JadwalHarian jadwal;

  /// Warna status per sekat; null = belum ada catatan (penanda berongga).
  final SemanticColorPair? Function(Sekat sekat) statusOf;
  final DateTime? now;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final mm = context.mm;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final marker = compact ? 12.0 : 26.0;
    final trackH = compact ? 4.0 : 6.0;
    final height = compact ? 14.0 : 62.0;
    final trackY = compact ? height / 2 : 13.0;

    return Semantics(
      label: 'Garis waktu hari ini: ${Sekat.values.map((s) => '${s.label} ${jadwal[s]}').join(', ')}',
      excludeSemantics: true,
      child: SizedBox(
        height: height,
        child: LayoutBuilder(
          builder: (context, c) {
            final w = c.maxWidth;
            double xOf(int minutes) =>
                (minutes / 1440 * w).clamp(marker / 2, w - marker / 2);

            final children = <Widget>[
              Positioned(
                left: 0,
                right: 0,
                top: trackY - trackH / 2,
                height: trackH,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: mm.sunken,
                    borderRadius: BorderRadius.circular(trackH),
                  ),
                ),
              ),
            ];

            for (final s in Sekat.values) {
              final m = menitDariJam(jadwal[s]);
              final pair = statusOf(s);
              if (!compact) {
                final x0 = (m - 30) / 1440 * w;
                final x1 = (m + 30) / 1440 * w;
                children.add(Positioned(
                  left: math.max(0, x0),
                  width: math.max(0, math.min(w, x1) - math.max(0, x0)),
                  top: trackY - trackH / 2,
                  height: trackH,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: (pair ?? mm.menunggu).border,
                      borderRadius: BorderRadius.circular(trackH),
                    ),
                  ),
                ));
              }
            }

            if (!compact && now != null) {
              final x = (now!.hour * 60 + now!.minute) / 1440 * w;
              children.add(Positioned(
                left: x - 1,
                top: trackY - 11,
                width: 2,
                height: 22,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: scheme.onSurface,
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
              ));
            }

            for (final s in Sekat.values) {
              final x = xOf(menitDariJam(jadwal[s]));
              final pair = statusOf(s);
              final filled = pair != null && pair != mm.menunggu;
              children.add(Positioned(
                left: x - marker / 2,
                top: trackY - marker / 2,
                width: marker,
                height: marker,
                child: Container(
                  decoration: BoxDecoration(
                    color: filled ? pair.solid : mm.card,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: filled ? pair.solid : mm.menunggu.solid,
                      width: compact ? 2 : 2.5,
                    ),
                  ),
                  child: compact
                      ? null
                      : Icon(
                          ikonUntukSekat(s),
                          size: 14,
                          color: filled
                              ? Colors.white
                              : scheme.onSurfaceVariant,
                        ),
                ),
              ));
              if (!compact) {
                children.add(Positioned(
                  left: (x - 28).clamp(0, w - 56),
                  width: 56,
                  top: trackY + marker / 2 + 6,
                  child: Text(
                    jadwal[s],
                    textAlign: TextAlign.center,
                    style: text.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontFeatures: tabularFigures,
                    ),
                  ),
                ));
              }
            }

            return Stack(clipBehavior: Clip.none, children: children);
          },
        ),
      ),
    );
  }
}
