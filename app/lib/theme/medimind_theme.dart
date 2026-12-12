import 'package:flutter/material.dart';

import '../models/models.dart';

/// Fitur font angka sejajar untuk jam (`HH:MM`), persentase, dan hitungan.
const List<FontFeature> tabularFigures = [FontFeature.tabularFigures()];

/// Pasangan warna foreground & container latar lembut untuk status/sekat.
class SemanticColorPair {
  const SemanticColorPair({
    required this.foreground,
    required this.container,
    required this.border,
  });

  final Color foreground;
  final Color container;
  final Color border;
}

/// Extension tema untuk warna status kepatuhan, sekat, dan Hero Card di Mode Terang & Gelap.
class MediMindColors extends ThemeExtension<MediMindColors> {
  const MediMindColors({
    required this.menunggu,
    required this.waktunyaMinum,
    required this.tepatWaktu,
    required this.terlambat,
    required this.terlewat,
    required this.pagi,
    required this.siang,
    required this.malam,
    required this.heroBackground,
    required this.heroBorder,
    required this.heroForeground,
    required this.heroMuted,
    required this.heroChipBg,
  });

  final SemanticColorPair menunggu;
  final SemanticColorPair waktunyaMinum;
  final SemanticColorPair tepatWaktu;
  final SemanticColorPair terlambat;
  final SemanticColorPair terlewat;
  final SemanticColorPair pagi;
  final SemanticColorPair siang;
  final SemanticColorPair malam;

  final Color heroBackground;
  final Color heroBorder;
  final Color heroForeground;
  final Color heroMuted;
  final Color heroChipBg;

  static const light = MediMindColors(
    menunggu: SemanticColorPair(
      foreground: Color(0xFF4B5550),
      container: Color(0xFFEFECE4),
      border: Color(0xFFD9D3C5),
    ),
    waktunyaMinum: SemanticColorPair(
      foreground: Color(0xFFB45309),
      container: Color(0xFFFEF3C7),
      border: Color(0xFFFCD34D),
    ),
    tepatWaktu: SemanticColorPair(
      foreground: Color(0xFF0D5C54),
      container: Color(0xFFD7ECE6),
      border: Color(0xFF9CD4C6),
    ),
    terlambat: SemanticColorPair(
      foreground: Color(0xFFB85D2B),
      container: Color(0xFFFDF0E7),
      border: Color(0xFFF3C6A8),
    ),
    terlewat: SemanticColorPair(
      foreground: Color(0xFFB91C1C),
      container: Color(0xFFFEF2F2),
      border: Color(0xFFFECACA),
    ),
    pagi: SemanticColorPair(
      foreground: Color(0xFFB45309),
      container: Color(0xFFFEF3C7),
      border: Color(0xFFFDE68A),
    ),
    siang: SemanticColorPair(
      foreground: Color(0xFF0369A1),
      container: Color(0xFFE0F2FE),
      border: Color(0xFFBAE6FD),
    ),
    malam: SemanticColorPair(
      foreground: Color(0xFF4338CA),
      container: Color(0xFFE6E8FF),
      border: Color(0xFFC7CDFE),
    ),
    heroBackground: Color(0xFF0D5C54),
    heroBorder: Color(0xFF09453F),
    heroForeground: Color(0xFFFFFDF9),
    heroMuted: Color(0xFFCAE7DF),
    heroChipBg: Color(0xFF156E65),
  );

  static const dark = MediMindColors(
    menunggu: SemanticColorPair(
      foreground: Color(0xFFB9C6C1),
      container: Color(0xFF1E2B27),
      border: Color(0xFF2F423C),
    ),
    waktunyaMinum: SemanticColorPair(
      foreground: Color(0xFFFCD34D),
      container: Color(0xFF422306),
      border: Color(0xFF8A4B08),
    ),
    tepatWaktu: SemanticColorPair(
      foreground: Color(0xFF6EE7B7),
      container: Color(0xFF0A3A31),
      border: Color(0xFF146657),
    ),
    terlambat: SemanticColorPair(
      foreground: Color(0xFFFDBA74),
      container: Color(0xFF3E1B0A),
      border: Color(0xFF8C411C),
    ),
    terlewat: SemanticColorPair(
      foreground: Color(0xFFFCA5A5),
      container: Color(0xFF420D0D),
      border: Color(0xFF8E2424),
    ),
    pagi: SemanticColorPair(
      foreground: Color(0xFFFCD34D),
      container: Color(0xFF3E2208),
      border: Color(0xFF703F0E),
    ),
    siang: SemanticColorPair(
      foreground: Color(0xFF7DD3FC),
      container: Color(0xFF0B354D),
      border: Color(0xFF145275),
    ),
    malam: SemanticColorPair(
      foreground: Color(0xFFA5B4FC),
      container: Color(0xFF1B1F4A),
      border: Color(0xFF31397A),
    ),
    heroBackground: Color(0xFF142E29),
    heroBorder: Color(0xFF234D45),
    heroForeground: Color(0xFFEEF5F2),
    heroMuted: Color(0xFFA2C4BA),
    heroChipBg: Color(0xFF1D4039),
  );

  SemanticColorPair untukStatus(StatusSekat status) {
    switch (status) {
      case StatusSekat.menunggu:
        return menunggu;
      case StatusSekat.waktunyaMinum:
        return waktunyaMinum;
      case StatusSekat.tepatWaktu:
        return tepatWaktu;
      case StatusSekat.terlambat:
        return terlambat;
      case StatusSekat.terlewat:
        return terlewat;
    }
  }

  SemanticColorPair untukHasil(HasilRiwayat hasil) {
    switch (hasil) {
      case HasilRiwayat.tepat:
        return tepatWaktu;
      case HasilRiwayat.terlambat:
        return terlambat;
      case HasilRiwayat.terlewat:
        return terlewat;
    }
  }

  SemanticColorPair untukSekat(Sekat sekat) {
    switch (sekat) {
      case Sekat.pagi:
        return pagi;
      case Sekat.siang:
        return siang;
      case Sekat.malam:
        return malam;
    }
  }

  @override
  MediMindColors copyWith({
    SemanticColorPair? menunggu,
    SemanticColorPair? waktunyaMinum,
    SemanticColorPair? tepatWaktu,
    SemanticColorPair? terlambat,
    SemanticColorPair? terlewat,
    SemanticColorPair? pagi,
    SemanticColorPair? siang,
    SemanticColorPair? malam,
    Color? heroBackground,
    Color? heroBorder,
    Color? heroForeground,
    Color? heroMuted,
    Color? heroChipBg,
  }) {
    return MediMindColors(
      menunggu: menunggu ?? this.menunggu,
      waktunyaMinum: waktunyaMinum ?? this.waktunyaMinum,
      tepatWaktu: tepatWaktu ?? this.tepatWaktu,
      terlambat: terlambat ?? this.terlambat,
      terlewat: terlewat ?? this.terlewat,
      pagi: pagi ?? this.pagi,
      siang: siang ?? this.siang,
      malam: malam ?? this.malam,
      heroBackground: heroBackground ?? this.heroBackground,
      heroBorder: heroBorder ?? this.heroBorder,
      heroForeground: heroForeground ?? this.heroForeground,
      heroMuted: heroMuted ?? this.heroMuted,
      heroChipBg: heroChipBg ?? this.heroChipBg,
    );
  }

  @override
  MediMindColors lerp(ThemeExtension<MediMindColors>? other, double t) {
    if (other is! MediMindColors) return this;
    return t < 0.5 ? this : other;
  }
}

/// Tema Material 3 MediMind: "Warm Linen & Botanical Pine" (Light) dan "Obsidian Pine" (Dark).
class MediMindTheme {
  const MediMindTheme._();

  static const String _fontFamily = 'PlusJakartaSans';

  static const ColorScheme _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF0D5C54),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFD7ECE6),
    onPrimaryContainer: Color(0xFF073B35),
    secondary: Color(0xFFB85D2B),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFF8E7DC),
    onSecondaryContainer: Color(0xFF57240A),
    tertiary: Color(0xFF4338CA),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFE6E8FF),
    onTertiaryContainer: Color(0xFF1E1B4B),
    error: Color(0xFFB91C1C),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFEF2F2),
    onErrorContainer: Color(0xFF7F1D1D),
    surface: Color(0xFFF6F4EF),
    onSurface: Color(0xFF1A201E),
    onSurfaceVariant: Color(0xFF5A6560),
    surfaceContainerLowest: Color(0xFFFFFDF9),
    surfaceContainerLow: Color(0xFFEFECE4),
    surfaceContainer: Color(0xFFE8E4DA),
    surfaceContainerHigh: Color(0xFFE0DBD0),
    surfaceContainerHighest: Color(0xFFD7D1C4),
    outline: Color(0xFFBEB7A9),
    outlineVariant: Color(0xFFE4DFD4),
  );

  static const ColorScheme _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF52D1B8),
    onPrimary: Color(0xFF052E28),
    primaryContainer: Color(0xFF143C35),
    onPrimaryContainer: Color(0xFFB5F0E3),
    secondary: Color(0xFFE59B6B),
    onSecondary: Color(0xFF3E1906),
    secondaryContainer: Color(0xFF3E2415),
    onSecondaryContainer: Color(0xFFFBDAC5),
    tertiary: Color(0xFFA5B4FC),
    onTertiary: Color(0xFF181C4A),
    tertiaryContainer: Color(0xFF1E2257),
    onTertiaryContainer: Color(0xFFE0E7FF),
    error: Color(0xFFF87171),
    onError: Color(0xFF450A0A),
    errorContainer: Color(0xFF420D0D),
    onErrorContainer: Color(0xFFFECACA),
    surface: Color(0xFF0D1311),
    onSurface: Color(0xFFEEF2F0),
    onSurfaceVariant: Color(0xFF9CB0A9),
    surfaceContainerLowest: Color(0xFF101715),
    surfaceContainerLow: Color(0xFF151E1B),
    surfaceContainer: Color(0xFF1C2824),
    surfaceContainerHigh: Color(0xFF23322D),
    surfaceContainerHighest: Color(0xFF2B3C36),
    outline: Color(0xFF435750),
    outlineVariant: Color(0xFF263530),
  );

  static ThemeData get light => _buildTheme(_lightScheme, MediMindColors.light);

  static ThemeData get dark => _buildTheme(_darkScheme, MediMindColors.dark);

  static ThemeData _buildTheme(
    ColorScheme colorScheme,
    MediMindColors semantic,
  ) {
    final isDark = colorScheme.brightness == Brightness.dark;
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );

    final baseText =
        (isDark ? Typography.material2021().white : Typography.material2021().black)
            .apply(
              fontFamily: _fontFamily,
              bodyColor: colorScheme.onSurface,
              displayColor: colorScheme.onSurface,
            );

    return ThemeData(
      useMaterial3: true,
      fontFamily: _fontFamily,
      colorScheme: colorScheme,
      textTheme: baseText,
      scaffoldBackgroundColor: colorScheme.surface,
      extensions: [semantic],
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        titleTextStyle: baseText.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: isDark
            ? colorScheme.surfaceContainerLow
            : colorScheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark
            ? colorScheme.surfaceContainerLow
            : colorScheme.surfaceContainerLowest,
        indicatorColor: colorScheme.primaryContainer,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: _fontFamily,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? colorScheme.onPrimaryContainer
                : colorScheme.onSurfaceVariant,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: isDark
            ? colorScheme.surfaceContainerLow
            : colorScheme.surfaceContainerLowest,
        indicatorColor: colorScheme.primaryContainer,
      ),
      dividerTheme: DividerThemeData(
        space: 1,
        thickness: 1,
        color: colorScheme.outlineVariant,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: buttonShape,
          textStyle: const TextStyle(
            fontFamily: _fontFamily,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: buttonShape,
          side: BorderSide(color: colorScheme.outline),
          textStyle: const TextStyle(
            fontFamily: _fontFamily,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: buttonShape,
          textStyle: const TextStyle(
            fontFamily: _fontFamily,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
        ),
        side: BorderSide(color: colorScheme.outlineVariant),
        selectedColor: colorScheme.primaryContainer,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark
            ? colorScheme.surfaceContainer
            : colorScheme.surfaceContainerLow,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
    );
  }
}
