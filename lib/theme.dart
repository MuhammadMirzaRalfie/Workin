import 'package:flutter/material.dart';

import 'models/exercise.dart';

/// Skala radius terpadu Workin.
abstract final class AppRadius {
  static const double sm = 10;
  static const double md = 16;
  static const double lg = 22;
  static const double pill = 999;
}

/// Palet "resep gerak": Studio Mineral (terang) & Obsidian Forest (gelap).
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.latar,
    required this.permukaan,
    required this.permukaanTinggi,
    required this.tinta,
    required this.tintaPudar,
    required this.garis,
    required this.matras,
    required this.matrasDeep,
    required this.onMatras,
    required this.matrasTeks,
    required this.kunyit,
    required this.onKunyit,
    required this.air,
    required this.onAir,
    required this.bahaya,
    required this.focusFullBody,
    required this.focusUpper,
    required this.focusLower,
    required this.focusPush,
    required this.focusPull,
    required this.focusCore,
    required this.focusHiit,
    required this.focusMobility,
  });

  /// Latar kanvas studio bersih.
  final Color latar;

  /// Kartu utama & permukaan terangkat.
  final Color permukaan;

  /// Track switcher, chip/tile inset, dan badge netral.
  final Color permukaanTinggi;

  /// Teks utama (kontras tinggi).
  final Color tinta;

  /// Teks sekunder & metadata (>5.5:1 di atas latar/permukaan).
  final Color tintaPudar;

  /// Hairline border, divider halus, dan batang grafik kosong.
  final Color garis;

  /// Aksen primer atletis: blok hari ini, tombol utama, fase pemanasan.
  final Color matras;

  /// Ujung gradasi tonal pada kartu hero.
  final Color matrasDeep;
  final Color onMatras;

  /// Hijau untuk teks, ikon, dan batang grafik di atas latar/permukaan.
  final Color matrasTeks;

  /// Aksen energi: CTA hero, PR, streak aktif, fase gerakan.
  final Color kunyit;
  final Color onKunyit;

  /// Fase istirahat, pemulihan, dan mobilitas.
  final Color air;
  final Color onAir;

  /// Aksi destruktif (Hentikan, Hapus).
  final Color bahaya;

  /// Warna aksen terpusat untuk 8 kategori [BodyFocus] (tanpa ungu/neon).
  final Color focusFullBody;
  final Color focusUpper;
  final Color focusLower;
  final Color focusPush;
  final Color focusPull;
  final Color focusCore;
  final Color focusHiit;
  final Color focusMobility;

  Color focusColor(BodyFocus focus) => switch (focus) {
    BodyFocus.fullBody => focusFullBody,
    BodyFocus.upper => focusUpper,
    BodyFocus.lower => focusLower,
    BodyFocus.push => focusPush,
    BodyFocus.pull => focusPull,
    BodyFocus.core => focusCore,
    BodyFocus.hiit => focusHiit,
    BodyFocus.mobility => focusMobility,
  };

  /// Mode terang ("Studio Mineral").
  static const light = AppPalette(
    latar: Color(0xFFF3F5F1),
    permukaan: Color(0xFFFFFFFF),
    permukaanTinggi: Color(0xFFE8EDE6),
    tinta: Color(0xFF111C17),
    tintaPudar: Color(0xFF52635B),
    garis: Color(0xFFDCE3DA),
    matras: Color(0xFF1E5B41),
    matrasDeep: Color(0xFF123C2A),
    onMatras: Color(0xFFFFFFFF),
    matrasTeks: Color(0xFF1B5E42),
    kunyit: Color(0xFFEAA81B),
    onKunyit: Color(0xFF111C17),
    air: Color(0xFF2B748B),
    onAir: Color(0xFFFFFFFF),
    bahaya: Color(0xFFC93B2B),
    focusFullBody: Color(0xFF1E5B41),
    focusUpper: Color(0xFF2E6378),
    focusLower: Color(0xFFB55635),
    focusPush: Color(0xFFB87F14),
    focusPull: Color(0xFF235244),
    focusCore: Color(0xFF5D732E),
    focusHiit: Color(0xFFC23B2B),
    focusMobility: Color(0xFF2B748B),
  );

  /// Mode gelap ("Obsidian Forest").
  static const dark = AppPalette(
    latar: Color(0xFF0D1411),
    permukaan: Color(0xFF16201B),
    permukaanTinggi: Color(0xFF202F28),
    tinta: Color(0xFFEDF3EE),
    tintaPudar: Color(0xFF99ACA2),
    garis: Color(0xFF283931),
    matras: Color(0xFF246B4D),
    matrasDeep: Color(0xFF15412E),
    onMatras: Color(0xFFF4F8F5),
    matrasTeks: Color(0xFF6BD09D),
    kunyit: Color(0xFFF0B429),
    onKunyit: Color(0xFF0D1411),
    air: Color(0xFF36839B),
    onAir: Color(0xFFFFFFFF),
    bahaya: Color(0xFFE86858),
    focusFullBody: Color(0xFF6BD09D),
    focusUpper: Color(0xFF78B4C9),
    focusLower: Color(0xFFE38C6B),
    focusPush: Color(0xFFF0B843),
    focusPull: Color(0xFF64B59A),
    focusCore: Color(0xFFA9C268),
    focusHiit: Color(0xFFE87364),
    focusMobility: Color(0xFF6CC1D4),
  );

  @override
  AppPalette copyWith({
    Color? latar,
    Color? permukaan,
    Color? permukaanTinggi,
    Color? tinta,
    Color? tintaPudar,
    Color? garis,
    Color? matras,
    Color? matrasDeep,
    Color? onMatras,
    Color? matrasTeks,
    Color? kunyit,
    Color? onKunyit,
    Color? air,
    Color? onAir,
    Color? bahaya,
    Color? focusFullBody,
    Color? focusUpper,
    Color? focusLower,
    Color? focusPush,
    Color? focusPull,
    Color? focusCore,
    Color? focusHiit,
    Color? focusMobility,
  }) => AppPalette(
    latar: latar ?? this.latar,
    permukaan: permukaan ?? this.permukaan,
    permukaanTinggi: permukaanTinggi ?? this.permukaanTinggi,
    tinta: tinta ?? this.tinta,
    tintaPudar: tintaPudar ?? this.tintaPudar,
    garis: garis ?? this.garis,
    matras: matras ?? this.matras,
    matrasDeep: matrasDeep ?? this.matrasDeep,
    onMatras: onMatras ?? this.onMatras,
    matrasTeks: matrasTeks ?? this.matrasTeks,
    kunyit: kunyit ?? this.kunyit,
    onKunyit: onKunyit ?? this.onKunyit,
    air: air ?? this.air,
    onAir: onAir ?? this.onAir,
    bahaya: bahaya ?? this.bahaya,
    focusFullBody: focusFullBody ?? this.focusFullBody,
    focusUpper: focusUpper ?? this.focusUpper,
    focusLower: focusLower ?? this.focusLower,
    focusPush: focusPush ?? this.focusPush,
    focusPull: focusPull ?? this.focusPull,
    focusCore: focusCore ?? this.focusCore,
    focusHiit: focusHiit ?? this.focusHiit,
    focusMobility: focusMobility ?? this.focusMobility,
  );

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      latar: c(latar, other.latar),
      permukaan: c(permukaan, other.permukaan),
      permukaanTinggi: c(permukaanTinggi, other.permukaanTinggi),
      tinta: c(tinta, other.tinta),
      tintaPudar: c(tintaPudar, other.tintaPudar),
      garis: c(garis, other.garis),
      matras: c(matras, other.matras),
      matrasDeep: c(matrasDeep, other.matrasDeep),
      onMatras: c(onMatras, other.onMatras),
      matrasTeks: c(matrasTeks, other.matrasTeks),
      kunyit: c(kunyit, other.kunyit),
      onKunyit: c(onKunyit, other.onKunyit),
      air: c(air, other.air),
      onAir: c(onAir, other.onAir),
      bahaya: c(bahaya, other.bahaya),
      focusFullBody: c(focusFullBody, other.focusFullBody),
      focusUpper: c(focusUpper, other.focusUpper),
      focusLower: c(focusLower, other.focusLower),
      focusPush: c(focusPush, other.focusPush),
      focusPull: c(focusPull, other.focusPull),
      focusCore: c(focusCore, other.focusCore),
      focusHiit: c(focusHiit, other.focusHiit),
      focusMobility: c(focusMobility, other.focusMobility),
    );
  }
}

extension PaletteContext on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
}

const _sans = 'PlusJakartaSans';
const _numeral = 'BarlowCondensed';

/// Eyebrow metadata pendek seperti tanggal, label fase, atau minggu berjalan.
TextStyle kickerStyle(BuildContext context, {Color? color}) => TextStyle(
  fontFamily: _sans,
  fontSize: 11.5,
  fontWeight: FontWeight.w700,
  letterSpacing: 0.85,
  height: 1.2,
  color: color ?? context.palette.tintaPudar,
);

/// Angka besar yang harus terbaca dari lantai: hitung mundur, ×10, kkal.
/// Tanpa [color], warnanya mengikuti teks di sekitarnya.
TextStyle numeralStyle(double size, {Color? color}) => TextStyle(
  fontFamily: _numeral,
  fontWeight: FontWeight.w700,
  fontSize: size,
  height: 1,
  color: color,
  fontFeatures: const [FontFeature.tabularFigures()],
);

ThemeData buildAppTheme(Brightness brightness) {
  final p = brightness == Brightness.dark ? AppPalette.dark : AppPalette.light;

  final scheme = ColorScheme(
    brightness: brightness,
    primary: p.matras,
    onPrimary: p.onMatras,
    secondary: p.kunyit,
    onSecondary: p.onKunyit,
    tertiary: p.air,
    onTertiary: p.onAir,
    error: p.bahaya,
    onError: Colors.white,
    surface: p.latar,
    onSurface: p.tinta,
    onSurfaceVariant: p.tintaPudar,
    surfaceContainerLowest: p.permukaan,
    surfaceContainerLow: p.latar,
    surfaceContainer: p.permukaanTinggi,
    surfaceContainerHigh: p.permukaanTinggi,
    surfaceContainerHighest: p.garis,
    outline: p.garis,
    outlineVariant: p.garis,
  );

  final textTheme = TextTheme(
    displaySmall: const TextStyle(
      fontSize: 34,
      fontWeight: FontWeight.w800,
      height: 1.08,
      letterSpacing: -0.8,
    ),
    headlineMedium: const TextStyle(
      fontSize: 28,
      fontWeight: FontWeight.w800,
      height: 1.15,
      letterSpacing: -0.5,
    ),
    titleLarge: const TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w800,
      height: 1.2,
      letterSpacing: -0.25,
    ),
    titleMedium: const TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      height: 1.3,
    ),
    titleSmall: const TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      height: 1.3,
    ),
    bodyLarge: const TextStyle(fontSize: 16, height: 1.5),
    bodyMedium: const TextStyle(fontSize: 14, height: 1.45),
    bodySmall: TextStyle(fontSize: 12, height: 1.4, color: p.tintaPudar),
    labelLarge: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
    labelMedium: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
    labelSmall: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
  );

  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: _sans,
    textTheme: textTheme,
  );

  TextStyle label(double size, FontWeight weight, Color color) => TextStyle(
    fontFamily: _sans,
    fontSize: size,
    fontWeight: weight,
    color: color,
  );

  return base.copyWith(
    extensions: [p],
    scaffoldBackgroundColor: p.latar,
    textTheme: base.textTheme.apply(bodyColor: p.tinta, displayColor: p.tinta),
    appBarTheme: AppBarTheme(
      backgroundColor: p.latar,
      foregroundColor: p.tinta,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: label(20, FontWeight.w800, p.tinta).copyWith(
        letterSpacing: -0.25,
      ),
    ),
    dividerTheme: DividerThemeData(color: p.garis, thickness: 1, space: 1),
    cardTheme: CardThemeData(
      color: p.permukaan,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: p.garis.withValues(alpha: 0.85)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        backgroundColor: p.matras,
        foregroundColor: p.onMatras,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(
          fontFamily: _sans,
          fontSize: 15.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        foregroundColor: p.tinta,
        side: BorderSide(color: p.tinta.withValues(alpha: 0.24), width: 1.2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(
          fontFamily: _sans,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: p.matrasTeks,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        textStyle: const TextStyle(
          fontFamily: _sans,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return p.onMatras;
        return p.permukaan;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return p.matras;
        return p.permukaanTinggi;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return Colors.transparent;
        return p.garis;
      }),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.tinta,
      contentTextStyle: label(14, FontWeight.w600, p.latar),
      actionTextColor: p.kunyit,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: p.permukaan,
      selectedColor: p.matras,
      side: BorderSide(color: p.garis),
      labelStyle: label(13, FontWeight.w600, p.tinta),
      secondaryLabelStyle: label(13, FontWeight.w600, p.onMatras),
      checkmarkColor: p.onMatras,
      showCheckmark: false,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: p.permukaan,
        foregroundColor: p.tinta,
        selectedBackgroundColor: p.tinta,
        selectedForegroundColor: p.latar,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        visualDensity: VisualDensity.compact,
        side: BorderSide(color: p.garis),
        textStyle: const TextStyle(
          fontFamily: _sans,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.permukaan,
      indicatorColor: p.matrasTeks.withValues(alpha: 0.16),
      surfaceTintColor: Colors.transparent,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return label(
          12,
          selected ? FontWeight.w800 : FontWeight.w600,
          selected ? p.matrasTeks : p.tintaPudar,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color:
              states.contains(WidgetState.selected)
                  ? p.matrasTeks
                  : p.tintaPudar,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.permukaan,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.garis),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.garis),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.matrasTeks, width: 2),
      ),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? p.matrasTeks : p.tintaPudar,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.permukaan,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.latar,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: p.garis,
      dragHandleSize: const Size(40, 4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: p.matrasTeks,
      linearTrackColor: p.garis,
    ),
  );
}
