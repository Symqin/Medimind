import 'package:flutter/material.dart';

import '../models/models.dart';

/// Fitur font angka sejajar untuk jam (`HH:MM`), persentase, dan hitungan.
const List<FontFeature> tabularFigures = [FontFeature.tabularFigures()];

/// Radius bersama: kartu lembut, kontrol, dan kapsul.
class MediMindRadius {
  const MediMindRadius._();

  static const double card = 24;
  static const double control = 16;
  static const double tile = 14;
  static const double pill = 999;
}

/// Pasangan warna status: teks/ikon, latar lembut, garis, dan warna penuh (titik/grafik).
class SemanticColorPair {
  const SemanticColorPair({
    required this.foreground,
    required this.container,
    required this.border,
    required this.solid,
  });

  final Color foreground;
  final Color container;
  final Color border;
  final Color solid;
}

/// Warna khusus MediMind di luar `ColorScheme`: status kepatuhan, dasar layar, dan kartu.
///
/// Aturan warna: mint (`colorScheme.primary`) hanya untuk hal yang bisa ditekan.
/// `Waktunya minum` memakai oranye alarm agar tidak tertukar dengan hijau `Tepat waktu`.
class MediMindColors extends ThemeExtension<MediMindColors> {
  const MediMindColors({
    required this.menunggu,
    required this.waktunyaMinum,
    required this.tepatWaktu,
    required this.terlambat,
    required this.terlewat,
    required this.ground,
    required this.card,
    required this.sunken,
    required this.hairline,
    required this.cardShadow,
    required this.online,
  });

  final SemanticColorPair menunggu;
  final SemanticColorPair waktunyaMinum;
  final SemanticColorPair tepatWaktu;
  final SemanticColorPair terlambat;
  final SemanticColorPair terlewat;

  /// Dasar layar (putih klinis kehijauan / hijau malam).
  final Color ground;

  /// Permukaan kartu.
  final Color card;

  /// Permukaan cekung di dalam kartu (ubin ikon, pemilih jam, jalur grafik).
  final Color sunken;

  /// Garis pembagi tipis di dalam kartu.
  final Color hairline;

  /// Warna bayangan lembut kartu.
  final Color cardShadow;

  /// Titik status Online.
  final Color online;

  static const light = MediMindColors(
    menunggu: SemanticColorPair(
      foreground: Color(0xFF4D6158),
      container: Color(0xFFECF3EF),
      border: Color(0xFFD5E3DC),
      solid: Color(0xFFAEC3B9),
    ),
    waktunyaMinum: SemanticColorPair(
      foreground: Color(0xFFB4410B),
      container: Color(0xFFFDE8DA),
      border: Color(0xFFF6C4A3),
      solid: Color(0xFFEA580C),
    ),
    tepatWaktu: SemanticColorPair(
      foreground: Color(0xFF2B6B22),
      container: Color(0xFFE4F2DD),
      border: Color(0xFFC2E0B6),
      solid: Color(0xFF3B8A2E),
    ),
    terlambat: SemanticColorPair(
      foreground: Color(0xFF7D5A00),
      container: Color(0xFFFBF1CF),
      border: Color(0xFFEEDB95),
      solid: Color(0xFFD4A017),
    ),
    terlewat: SemanticColorPair(
      foreground: Color(0xFFA8232C),
      container: Color(0xFFFBE3E4),
      border: Color(0xFFF2BFC2),
      solid: Color(0xFFC8323A),
    ),
    ground: Color(0xFFF4FAF7),
    card: Color(0xFFFFFFFF),
    sunken: Color(0xFFE8F3EE),
    hairline: Color(0xFFDDEBE4),
    cardShadow: Color(0x1410261F),
    online: Color(0xFF3B8A2E),
  );

  static const dark = MediMindColors(
    menunggu: SemanticColorPair(
      foreground: Color(0xFFB2C6BC),
      container: Color(0xFF1A2C25),
      border: Color(0xFF2A4037),
      solid: Color(0xFF4E6A5E),
    ),
    waktunyaMinum: SemanticColorPair(
      foreground: Color(0xFFFDBA8C),
      container: Color(0xFF43200C),
      border: Color(0xFF7A3B17),
      solid: Color(0xFFF97316),
    ),
    tepatWaktu: SemanticColorPair(
      foreground: Color(0xFFA6DA97),
      container: Color(0xFF1A3314),
      border: Color(0xFF2D5424),
      solid: Color(0xFF6BBF5A),
    ),
    terlambat: SemanticColorPair(
      foreground: Color(0xFFF0CF6A),
      container: Color(0xFF382C08),
      border: Color(0xFF634E15),
      solid: Color(0xFFE5B931),
    ),
    terlewat: SemanticColorPair(
      foreground: Color(0xFFF7A1A5),
      container: Color(0xFF441A1E),
      border: Color(0xFF6E2C32),
      solid: Color(0xFFE5646B),
    ),
    ground: Color(0xFF0B1613),
    card: Color(0xFF12221D),
    sunken: Color(0xFF1A2E27),
    hairline: Color(0xFF22382F),
    cardShadow: Color(0x33000000),
    online: Color(0xFF6BBF5A),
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

  @override
  MediMindColors copyWith({
    SemanticColorPair? menunggu,
    SemanticColorPair? waktunyaMinum,
    SemanticColorPair? tepatWaktu,
    SemanticColorPair? terlambat,
    SemanticColorPair? terlewat,
    Color? ground,
    Color? card,
    Color? sunken,
    Color? hairline,
    Color? cardShadow,
    Color? online,
  }) {
    return MediMindColors(
      menunggu: menunggu ?? this.menunggu,
      waktunyaMinum: waktunyaMinum ?? this.waktunyaMinum,
      tepatWaktu: tepatWaktu ?? this.tepatWaktu,
      terlambat: terlambat ?? this.terlambat,
      terlewat: terlewat ?? this.terlewat,
      ground: ground ?? this.ground,
      card: card ?? this.card,
      sunken: sunken ?? this.sunken,
      hairline: hairline ?? this.hairline,
      cardShadow: cardShadow ?? this.cardShadow,
      online: online ?? this.online,
    );
  }

  @override
  MediMindColors lerp(ThemeExtension<MediMindColors>? other, double t) {
    if (other is! MediMindColors) return this;
    return t < 0.5 ? this : other;
  }
}

/// Akses singkat ke [MediMindColors] dari `BuildContext`.
extension MediMindContext on BuildContext {
  MediMindColors get mm =>
      Theme.of(this).extension<MediMindColors>() ?? MediMindColors.light;
}

/// Tema Material 3 MediMind bernuansa klinis: putih kehijauan, kartu putih, satu warna aksi mint segar.
class MediMindTheme {
  const MediMindTheme._();

  static const String fontFamily = 'Figtree';

  static const ColorScheme _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF0B7F5E),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFD8F2E8),
    onPrimaryContainer: Color(0xFF04402F),
    secondary: Color(0xFF4D6158),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFECF3EF),
    onSecondaryContainer: Color(0xFF10261F),
    tertiary: Color(0xFF2B6B22),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFE4F2DD),
    onTertiaryContainer: Color(0xFF173D11),
    error: Color(0xFFC8323A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFBE3E4),
    onErrorContainer: Color(0xFF6B1219),
    surface: Color(0xFFF4FAF7),
    onSurface: Color(0xFF10261F),
    onSurfaceVariant: Color(0xFF4A6359),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFFFFFFF),
    surfaceContainer: Color(0xFFE8F3EE),
    surfaceContainerHigh: Color(0xFFDFEEE7),
    surfaceContainerHighest: Color(0xFFD4E7DE),
    outline: Color(0xFFBFD5CA),
    outlineVariant: Color(0xFFDDEBE4),
    inverseSurface: Color(0xFF10261F),
    onInverseSurface: Color(0xFFF4FAF7),
    inversePrimary: Color(0xFF7FD8B8),
  );

  static const ColorScheme _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF5FD3A8),
    onPrimary: Color(0xFF032A1D),
    primaryContainer: Color(0xFF0E3D2E),
    onPrimaryContainer: Color(0xFFC3F2DF),
    secondary: Color(0xFFB2C6BC),
    onSecondary: Color(0xFF0C1A15),
    secondaryContainer: Color(0xFF1A2C25),
    onSecondaryContainer: Color(0xFFE6F2EC),
    tertiary: Color(0xFFA6DA97),
    onTertiary: Color(0xFF0E2409),
    tertiaryContainer: Color(0xFF1A3314),
    onTertiaryContainer: Color(0xFFCDEEC2),
    error: Color(0xFFF7A1A5),
    onError: Color(0xFF3A0A0E),
    errorContainer: Color(0xFF441A1E),
    onErrorContainer: Color(0xFFFFD9DB),
    surface: Color(0xFF0B1613),
    onSurface: Color(0xFFE6F2EC),
    onSurfaceVariant: Color(0xFF9DB8AC),
    surfaceContainerLowest: Color(0xFF07100D),
    surfaceContainerLow: Color(0xFF12221D),
    surfaceContainer: Color(0xFF1A2E27),
    surfaceContainerHigh: Color(0xFF22382F),
    surfaceContainerHighest: Color(0xFF2B443A),
    outline: Color(0xFF3B574B),
    outlineVariant: Color(0xFF22382F),
    inverseSurface: Color(0xFFE6F2EC),
    onInverseSurface: Color(0xFF10261F),
    inversePrimary: Color(0xFF0B7F5E),
  );

  static ThemeData get light => _buildTheme(_lightScheme, MediMindColors.light);

  static ThemeData get dark => _buildTheme(_darkScheme, MediMindColors.dark);

  static TextTheme _textTheme(Color ink, Color muted) {
    TextStyle s(double size, FontWeight w, double height, {double ls = 0, Color? c}) {
      return TextStyle(
        fontFamily: fontFamily,
        fontSize: size,
        fontWeight: w,
        height: height,
        letterSpacing: ls,
        color: c ?? ink,
      );
    }

    return TextTheme(
      displayLarge: s(44, FontWeight.w700, 1.05, ls: -1.2),
      displayMedium: s(38, FontWeight.w700, 1.08, ls: -1.0),
      displaySmall: s(32, FontWeight.w700, 1.1, ls: -0.8),
      headlineLarge: s(30, FontWeight.w700, 1.12, ls: -0.6),
      headlineMedium: s(26, FontWeight.w700, 1.15, ls: -0.4),
      headlineSmall: s(22, FontWeight.w700, 1.2, ls: -0.2),
      titleLarge: s(20, FontWeight.w700, 1.25, ls: -0.1),
      titleMedium: s(17, FontWeight.w600, 1.3),
      titleSmall: s(15, FontWeight.w600, 1.3),
      bodyLarge: s(16, FontWeight.w400, 1.45),
      bodyMedium: s(15, FontWeight.w400, 1.45),
      bodySmall: s(13, FontWeight.w400, 1.4, c: muted),
      labelLarge: s(15, FontWeight.w600, 1.2),
      labelMedium: s(13, FontWeight.w600, 1.2),
      labelSmall: s(12, FontWeight.w600, 1.2, ls: 0.1),
    );
  }

  static ThemeData _buildTheme(ColorScheme scheme, MediMindColors mm) {
    final text = _textTheme(scheme.onSurface, scheme.onSurfaceVariant);
    final controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(MediMindRadius.control),
    );
    const buttonText = TextStyle(
      fontFamily: fontFamily,
      fontSize: 16,
      fontWeight: FontWeight.w700,
      letterSpacing: 0,
    );

    OutlineInputBorder inputBorder(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(MediMindRadius.control),
          borderSide: BorderSide(color: c, width: w),
        );

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      colorScheme: scheme,
      textTheme: text,
      scaffoldBackgroundColor: mm.ground,
      canvasColor: mm.ground,
      extensions: [mm],
      splashFactory: InkSparkle.splashFactory,
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: scheme.primary,
        selectionColor: scheme.primary.withValues(alpha: 0.25),
        selectionHandleColor: scheme.primary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: mm.ground,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: mm.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MediMindRadius.card),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: mm.card,
        indicatorColor: scheme.primaryContainer,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 76,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 24,
            color: selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: fontFamily,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: mm.card,
        indicatorColor: scheme.primaryContainer,
        selectedIconTheme: IconThemeData(color: scheme.onPrimaryContainer),
        unselectedIconTheme: IconThemeData(color: scheme.onSurfaceVariant),
        selectedLabelTextStyle: text.labelMedium,
        unselectedLabelTextStyle:
            text.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
      ),
      dividerTheme: DividerThemeData(space: 1, thickness: 1, color: mm.hairline),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: controlShape,
          textStyle: buttonText,
          disabledBackgroundColor: scheme.onSurface.withValues(alpha: 0.08),
          disabledForegroundColor: scheme.onSurface.withValues(alpha: 0.4),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: controlShape,
          foregroundColor: scheme.onSurface,
          side: BorderSide(color: scheme.outline),
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: controlShape,
          textStyle: buttonText.copyWith(fontSize: 15),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: scheme.onSurface,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
          textStyle: WidgetStatePropertyAll(text.labelLarge),
          side: WidgetStatePropertyAll(BorderSide(color: scheme.outline)),
          shape: const WidgetStatePropertyAll(StadiumBorder()),
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? scheme.onSurface
                : Colors.transparent,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? scheme.surface
                : scheme.onSurface,
          ),
          iconColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? scheme.surface
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.outline),
        backgroundColor: Colors.transparent,
        selectedColor: scheme.onSurface,
        checkmarkColor: scheme.surface,
        labelStyle: text.labelLarge,
        secondaryLabelStyle: text.labelLarge?.copyWith(color: scheme.surface),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        showCheckmark: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: mm.card,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        labelStyle: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
        floatingLabelStyle: text.bodyMedium?.copyWith(
          color: scheme.primary,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
        prefixIconColor: scheme.onSurfaceVariant,
        border: inputBorder(scheme.outline),
        enabledBorder: inputBorder(scheme.outline),
        focusedBorder: inputBorder(scheme.primary, 2),
        errorBorder: inputBorder(scheme.error),
        focusedErrorBorder: inputBorder(scheme.error, 2),
        errorStyle: text.bodySmall?.copyWith(color: scheme.error),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: text.bodyMedium?.copyWith(color: scheme.onInverseSurface),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MediMindRadius.control),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: mm.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
        ),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: mm.card,
        hourMinuteShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MediMindRadius.control),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
      ),
    );
  }
}
