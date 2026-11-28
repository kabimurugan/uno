import 'package:material_ui/material_ui.dart';

/// Central design tokens — Modern Minimal + Neon.
abstract final class AppTheme {
  static const brand = 'VOLT';

  // Colours
  static const navy = Color(0xFF070B1A);
  static const navyDeep = Color(0xFF04060F);
  static const navyPanel = Color(0xFF10182E);
  static const electric = Color(0xFF3D8BFF);
  static const electricSoft = Color(0xFF6AA8FF);
  static const violet = Color(0xFF9B5CFF);
  static const violetSoft = Color(0xFFB88AFF);
  static const danger = Color(0xFFFF4D6D);
  static const warn = Color(0xFFFFC14D);
  static const text = Color(0xFFE8EEFF);
  static const textDim = Color(0xFF8B97B8);
  static const outline = Color(0x33A8B8FF);

  // Card colours (readable, not colour-only)
  static const cardRed = Color(0xFFE53935);
  static const cardBlue = Color(0xFF1E88E5);
  static const cardGreen = Color(0xFF43A047);
  static const cardYellow = Color(0xFFF9A825);
  static const cardWildA = Color(0xFF1A1A2E);
  static const cardWildB = Color(0xFF2D1B4E);
  static const cardFace = Color(0xFFF4F7FF);
  static const cardInk = Color(0xFF1A1A2E);
  static const cardBackA = Color(0xFF12182C);
  static const cardBackB = Color(0xFF1B1040);
  static const cardBackC = Color(0xFF0B1E3A);

  // Spacing
  static const spaceXs = 4.0;
  static const spaceSm = 8.0;
  static const spaceMd = 16.0;
  static const spaceLg = 24.0;
  static const spaceXl = 32.0;

  // Radius
  static const radiusSm = 8.0;
  static const radiusMd = 14.0;
  static const radiusLg = 20.0;
  static const radiusPill = 999.0;

  // Card proportions (width : height ≈ 5 : 7)
  static const cardAspect = 5 / 7;
  static const cardRadius = 10.0;

  // Motion
  static const durFast = Duration(milliseconds: 120);
  static const durNormal = Duration(milliseconds: 220);
  static const durSlow = Duration(milliseconds: 420);
  static const durEnter = Duration(milliseconds: 560);
  static const curveSnap = Curves.easeOutCubic;
  static const curveSoft = Curves.easeInOutCubic;

  /// Minimum playable card width for touch readability on small landscapes.
  static const cardMinWidth = 48.0;

  static List<BoxShadow> neonGlow(Color color, {double blur = 16}) => [
    BoxShadow(
      color: color.withValues(alpha: 0.35),
      blurRadius: blur,
      spreadRadius: 0.5,
    ),
  ];

  static ThemeData dark() {
    final base = ColorScheme.fromSeed(
      seedColor: electric,
      brightness: Brightness.dark,
      primary: electric,
      secondary: violet,
      surface: navyPanel,
      error: danger,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: base.copyWith(
        surface: navyPanel,
        onSurface: text,
        onSurfaceVariant: textDim,
      ),
      scaffoldBackgroundColor: navy,
      fontFamily: 'Roboto',
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 42,
          fontWeight: FontWeight.w800,
          letterSpacing: 6,
          color: text,
        ),
        headlineMedium: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          letterSpacing: 2,
          color: text,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: text,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: text,
        ),
        bodySmall: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          color: textDim,
        ),
        labelLarge: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          color: text,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: navyDeep.withValues(alpha: 0.85),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: spaceMd,
          vertical: spaceSm + 4,
        ),
        hintStyle: const TextStyle(color: textDim),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: electric, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: danger),
        ),
      ),
    );
  }
}
