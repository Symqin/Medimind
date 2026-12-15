import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/medimind_theme.dart';
import 'status_badge.dart';

/// Logo resmi MediMind dari aset `assets/icon/medimind_logo.png`.
class MediMindMark extends StatelessWidget {
  const MediMindMark({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Logo MediMind',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.26),
        child: Image.asset(
          'assets/icon/medimind_logo.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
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

/// Kerangka halaman tab: header rapi setinggi standar tanpa ruang kosong berlebih.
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
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(title, style: text.headlineSmall),
        actions: actions,
        toolbarHeight: 60,
        titleSpacing: 20,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: children,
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

/// Garis hari 3 tahap (Pagi, Siang, Malam) dengan jarak merata agar penanda & jam
/// tidak pernah bertumpuk meskipun jadwal antar sekat berdekatan.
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
    final sekatList = Sekat.values;

    Widget buildNode(Sekat s) {
      final pair = statusOf(s);
      final filled = pair != null && pair != mm.menunggu;
      final marker = compact ? 12.0 : 28.0;
      return Container(
        width: marker,
        height: marker,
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
                color: filled ? Colors.white : scheme.onSurfaceVariant,
              ),
      );
    }

    Widget buildConnector(int leftIndex) {
      final pair = statusOf(sekatList[leftIndex]);
      final done = pair != null && pair != mm.menunggu;
      return Expanded(
        child: Container(
          height: compact ? 3 : 4,
          margin: EdgeInsets.symmetric(horizontal: compact ? 3 : 6),
          decoration: BoxDecoration(
            color: done ? pair.border : mm.sunken,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      );
    }

    return Semantics(
      label:
          'Garis waktu hari ini: ${sekatList.map((s) => '${s.label} ${jadwal[s]}').join(', ')}',
      excludeSemantics: true,
      child: compact
          ? SizedBox(
              height: 16,
              child: Row(
                children: [
                  buildNode(sekatList[0]),
                  buildConnector(0),
                  buildNode(sekatList[1]),
                  buildConnector(1),
                  buildNode(sekatList[2]),
                ],
              ),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      buildNode(sekatList[0]),
                      buildConnector(0),
                      buildNode(sekatList[1]),
                      buildConnector(1),
                      buildNode(sekatList[2]),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (final s in sekatList)
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              s.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.labelSmall?.copyWith(
                                color: scheme.onSurface,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              jadwal[s],
                              maxLines: 1,
                              style: text.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                                fontFeatures: tabularFigures,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
    );
  }
}
