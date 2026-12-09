import 'package:flutter/material.dart';

enum SwerteColorMode {
  daylightCrisp,
  warmPaper,
  midnightSlate,
  highContrastGold,
  softSage,
}

class SwertePalette {
  final Color primary;
  final Color onPrimary;
  final Color primaryTint;
  final Color onPrimaryTint;
  final Color indigoBadge;
  final Color onIndigoBadge;
  final Color indigoTint;
  final Color onIndigoTint;
  final Color emeraldWin;
  final Color emeraldTint;
  final Color onEmeraldTint;
  final Color emeraldDeep;
  final Color hotGold;
  final Color hotAmberTint;
  final Color onHotAmberTint;
  final Color hotOrange;
  final Color hotTint;
  final Color onHotTint;
  final Color coldSky;
  final Color coldTint;
  final Color onColdTint;
  final Color surface;
  final Color onSurface;
  final Color onSurfaceSecondary;
  final Color surfaceCard;
  final Color onSurfaceCard;
  final Color surfaceSubtle;
  final Color onSurfaceMuted;
  final Color outline;
  final Color outlineStrong;
  final Brightness brightness;

  const SwertePalette({
    required this.primary,
    required this.onPrimary,
    required this.primaryTint,
    required this.onPrimaryTint,
    required this.indigoBadge,
    required this.onIndigoBadge,
    required this.indigoTint,
    required this.onIndigoTint,
    required this.emeraldWin,
    required this.emeraldTint,
    required this.onEmeraldTint,
    required this.emeraldDeep,
    required this.hotGold,
    required this.hotAmberTint,
    required this.onHotAmberTint,
    required this.hotOrange,
    required this.hotTint,
    required this.onHotTint,
    required this.coldSky,
    required this.coldTint,
    required this.onColdTint,
    required this.surface,
    required this.onSurface,
    required this.onSurfaceSecondary,
    required this.surfaceCard,
    required this.onSurfaceCard,
    required this.surfaceSubtle,
    required this.onSurfaceMuted,
    required this.outline,
    required this.outlineStrong,
    required this.brightness,
  });

  static const daylightCrisp = SwertePalette(
    primary: Color(0xFF1D4ED8),
    onPrimary: Color(0xFFFFFFFF),
    primaryTint: Color(0xFFEFEFFF),
    onPrimaryTint: Color(0xFF002682),
    indigoBadge: Color(0xFF4F46E5),
    onIndigoBadge: Color(0xFFFFFFFF),
    indigoTint: Color(0xFFF2EFFF),
    onIndigoTint: Color(0xFF1D00A5),
    emeraldWin: Color(0xFF10B981),
    emeraldTint: Color(0xFFECFDF5),
    onEmeraldTint: Color(0xFF003824),
    emeraldDeep: Color(0xFF047857),
    hotGold: Color(0xFFD97706),
    hotAmberTint: Color(0xFFFEF3C7),
    onHotAmberTint: Color(0xFF78350F),
    hotOrange: Color(0xFFF97316),
    hotTint: Color(0xFFFFEDE6),
    onHotTint: Color(0xFF783200),
    coldSky: Color(0xFF0284C7),
    coldTint: Color(0xFFE7F2FF),
    onColdTint: Color(0xFF003351),
    surface: Color(0xFFF8FAFC),
    onSurface: Color(0xFF0F172A),
    onSurfaceSecondary: Color(0xFF1E293B),
    surfaceCard: Color(0xFFFFFFFF),
    onSurfaceCard: Color(0xFF0F172A),
    surfaceSubtle: Color(0xFFE2E8F0),
    onSurfaceMuted: Color(0xFF475569),
    outline: Color(0xFFCBD5E1),
    outlineStrong: Color(0xFF94A3B8),
    brightness: Brightness.light,
  );

  static const warmPaper = SwertePalette(
    primary: Color(0xFF9A3412),
    onPrimary: Color(0xFFFFFFFF),
    primaryTint: Color(0xFFF5E6D3),
    onPrimaryTint: Color(0xFF4A321F),
    indigoBadge: Color(0xFF6D28D9),
    onIndigoBadge: Color(0xFFFFFFFF),
    indigoTint: Color(0xFFF3E8FF),
    onIndigoTint: Color(0xFF4C1D95),
    emeraldWin: Color(0xFF10B981),
    emeraldTint: Color(0xFFECFDF5),
    onEmeraldTint: Color(0xFF003824),
    emeraldDeep: Color(0xFF047857),
    hotGold: Color(0xFFD97706),
    hotAmberTint: Color(0xFFFEF3C7),
    onHotAmberTint: Color(0xFF78350F),
    hotOrange: Color(0xFFEA580C),
    hotTint: Color(0xFFFFEDE6),
    onHotTint: Color(0xFF783200),
    coldSky: Color(0xFF0284C7),
    coldTint: Color(0xFFE7F2FF),
    onColdTint: Color(0xFF003351),
    surface: Color(0xFFFAF3E0),
    onSurface: Color(0xFF4A321F),
    onSurfaceSecondary: Color(0xFF5C4028),
    surfaceCard: Color(0xFFFFFDF7),
    onSurfaceCard: Color(0xFF4A321F),
    surfaceSubtle: Color(0xFFEFE4CE),
    onSurfaceMuted: Color(0xFF6E533B),
    outline: Color(0xFFD6C7AE),
    outlineStrong: Color(0xFFB5A082),
    brightness: Brightness.light,
  );

  static const midnightSlate = SwertePalette(
    primary: Color(0xFF38BDF8),
    onPrimary: Color(0xFF0F172A),
    primaryTint: Color(0xFF1E3A5F),
    onPrimaryTint: Color(0xFFE0F2FE),
    indigoBadge: Color(0xFF818CF8),
    onIndigoBadge: Color(0xFF0F172A),
    indigoTint: Color(0xFF2E2A5E),
    onIndigoTint: Color(0xFFE0E7FF),
    emeraldWin: Color(0xFF34D399),
    emeraldTint: Color(0xFF064E3B),
    onEmeraldTint: Color(0xFFD1FAE5),
    emeraldDeep: Color(0xFF10B981),
    hotGold: Color(0xFFFBBF24),
    hotAmberTint: Color(0xFF451A03),
    onHotAmberTint: Color(0xFFFEF3C7),
    hotOrange: Color(0xFFFB923C),
    hotTint: Color(0xFF431407),
    onHotTint: Color(0xFFFFEDD5),
    coldSky: Color(0xFF38BDF8),
    coldTint: Color(0xFF0C4A6E),
    onColdTint: Color(0xFFE0F2FE),
    surface: Color(0xFF0F172A),
    onSurface: Color(0xFFF8FAFC),
    onSurfaceSecondary: Color(0xFFCBD5E1),
    surfaceCard: Color(0xFF1E293B),
    onSurfaceCard: Color(0xFFF8FAFC),
    surfaceSubtle: Color(0xFF334155),
    onSurfaceMuted: Color(0xFF94A3B8),
    outline: Color(0xFF334155),
    outlineStrong: Color(0xFF64748B),
    brightness: Brightness.dark,
  );

  static const highContrastGold = SwertePalette(
    primary: Color(0xFFFACC15),
    onPrimary: Color(0xFF000000),
    primaryTint: Color(0xFF292200),
    onPrimaryTint: Color(0xFFFACC15),
    indigoBadge: Color(0xFFFACC15),
    onIndigoBadge: Color(0xFF000000),
    indigoTint: Color(0xFF1F1F1F),
    onIndigoTint: Color(0xFFFACC15),
    emeraldWin: Color(0xFF4ADE80),
    emeraldTint: Color(0xFF052E16),
    onEmeraldTint: Color(0xFFBBF7D0),
    emeraldDeep: Color(0xFF22C55E),
    hotGold: Color(0xFFFACC15),
    hotAmberTint: Color(0xFF292200),
    onHotAmberTint: Color(0xFFFACC15),
    hotOrange: Color(0xFFFB923C),
    hotTint: Color(0xFF2A1200),
    onHotTint: Color(0xFFFED7AA),
    coldSky: Color(0xFF38BDF8),
    coldTint: Color(0xFF082F49),
    onColdTint: Color(0xFFBAE6FD),
    surface: Color(0xFF000000),
    onSurface: Color(0xFFFFFFFF),
    onSurfaceSecondary: Color(0xFFFDE047),
    surfaceCard: Color(0xFF121212),
    onSurfaceCard: Color(0xFFFFFFFF),
    surfaceSubtle: Color(0xFF262626),
    onSurfaceMuted: Color(0xFFE5E5E5),
    outline: Color(0xFFFACC15),
    outlineStrong: Color(0xFFFFFFFF),
    brightness: Brightness.dark,
  );

  static const softSage = SwertePalette(
    primary: Color(0xFF14532D),
    onPrimary: Color(0xFFFFFFFF),
    primaryTint: Color(0xFFD1FAE5),
    onPrimaryTint: Color(0xFF14532D),
    indigoBadge: Color(0xFF166534),
    onIndigoBadge: Color(0xFFFFFFFF),
    indigoTint: Color(0xFFDCFCE7),
    onIndigoTint: Color(0xFF14532D),
    emeraldWin: Color(0xFF10B981),
    emeraldTint: Color(0xFFECFDF5),
    onEmeraldTint: Color(0xFF003824),
    emeraldDeep: Color(0xFF047857),
    hotGold: Color(0xFFD97706),
    hotAmberTint: Color(0xFFFEF3C7),
    onHotAmberTint: Color(0xFF78350F),
    hotOrange: Color(0xFFF97316),
    hotTint: Color(0xFFFFEDE6),
    onHotTint: Color(0xFF783200),
    coldSky: Color(0xFF0284C7),
    coldTint: Color(0xFFE7F2FF),
    onColdTint: Color(0xFF003351),
    surface: Color(0xFFE6F4EA),
    onSurface: Color(0xFF14532D),
    onSurfaceSecondary: Color(0xFF166534),
    surfaceCard: Color(0xFFFFFFFF),
    onSurfaceCard: Color(0xFF14532D),
    surfaceSubtle: Color(0xFFD1E7D8),
    onSurfaceMuted: Color(0xFF3F624D),
    outline: Color(0xFFA7C9B3),
    outlineStrong: Color(0xFF6B9E7E),
    brightness: Brightness.light,
  );

  static SwertePalette of(SwerteColorMode mode) {
    switch (mode) {
      case SwerteColorMode.daylightCrisp:
        return daylightCrisp;
      case SwerteColorMode.warmPaper:
        return warmPaper;
      case SwerteColorMode.midnightSlate:
        return midnightSlate;
      case SwerteColorMode.highContrastGold:
        return highContrastGold;
      case SwerteColorMode.softSage:
        return softSage;
    }
  }
}

class SwerteTheme {
  static ThemeData buildTheme(SwertePalette p) {
    return ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      scaffoldBackgroundColor: p.surface,
      colorScheme: ColorScheme(
        brightness: p.brightness,
        primary: p.primary,
        onPrimary: p.onPrimary,
        secondary: p.emeraldDeep,
        onSecondary: p.onPrimary,
        error: const Color(0xFFDC2626),
        onError: Colors.white,
        surface: p.surfaceCard,
        onSurface: p.onSurface,
      ),
      textTheme: TextTheme(
        displayLarge: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          height: 34 / 28,
          letterSpacing: -0.4,
          color: p.onSurface,
        ),
        headlineLarge: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          height: 30 / 24,
          letterSpacing: -0.25,
          color: p.onSurface,
        ),
        headlineMedium: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          height: 26 / 22,
          letterSpacing: -0.2,
          color: p.onSurface,
        ),
        titleLarge: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          height: 26 / 20,
          letterSpacing: -0.1,
          color: p.onSurface,
        ),
        bodyLarge: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          height: 26 / 18,
          color: p.onSurface,
        ),
        bodyMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          height: 22 / 16,
          color: p.onSurfaceSecondary,
        ),
        bodySmall: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          height: 20 / 15,
          color: p.onSurfaceMuted,
        ),
        labelLarge: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          height: 20 / 16,
          color: p.onSurface,
        ),
        labelMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          height: 18 / 14,
          color: p.onSurface,
        ),
        labelSmall: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          height: 16 / 13,
          color: p.onSurfaceMuted,
        ),
      ),
    );
  }
}
