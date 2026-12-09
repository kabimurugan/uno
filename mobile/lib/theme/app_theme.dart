import 'package:material_ui/material_ui.dart';

/// Cinematic VOLT design tokens — void arena + electric neon.
abstract final class AppTheme {
  static const brand = 'VOLT';

  // Void / panels
  static const navy = Color(0xFF03050C);
  static const navyDeep = Color(0xFF010208);
  static const navyPanel = Color(0xCC0C1228);
  static const glass = Color(0x66101830);
  static const electric = Color(0xFF00E5FF);
  static const electricSoft = Color(0xFF7AFFFF);
  static const violet = Color(0xFFFF2BD6);
  static const violetSoft = Color(0xFFFF7AE8);
  static const gold = Color(0xFFFFD56A);
  static const danger = Color(0xFFFF3B5C);
  static const warn = Color(0xFFFFB020);
  static const text = Color(0xFFF2F6FF);
  static const textDim = Color(0xFF8A96B8);
  static const outline = Color(0x44A8C4FF);

  // Card colours (glyphs + colour, never colour-only)
  static const cardRed = Color(0xFFE53935);
  static const cardBlue = Color(0xFF1E88E5);
  static const cardGreen = Color(0xFF43A047);
  static const cardYellow = Color(0xFFF9A825);
  static const cardWildA = Color(0xFF12101F);
  static const cardWildB = Color(0xFF2A1248);
  static const cardFace = Color(0xFFF7F9FF);
  static const cardInk = Color(0xFF101428);
  static const cardBackA = Color(0xFF0A1024);
  static const cardBackB = Color(0xFF1A0A38);
  static const cardBackC = Color(0xFF062038);

  static const spaceXs = 4.0;
  static const spaceSm = 8.0;
  static const spaceMd = 16.0;
  static const spaceLg = 24.0;
  static const spaceXl = 32.0;

  static const radiusSm = 8.0;
  static const radiusMd = 16.0;
  static const radiusLg = 22.0;
  static const radiusPill = 999.0;

  static const cardAspect = 5 / 7;
  static const cardRadius = 12.0;
  static const cardMinWidth = 48.0;

  static const durFast = Duration(milliseconds: 110);
  static const durNormal = Duration(milliseconds: 240);
  static const durSlow = Duration(milliseconds: 420);
  static const durEnter = Duration(milliseconds: 640);
  static const curveSnap = Curves.easeOutBack;
  static const curveSoft = Curves.easeInOutCubic;
  static const curveSpring = Curves.elasticOut;

  static List<BoxShadow> neonGlow(Color color, {double blur = 18}) => [
    BoxShadow(
      color: color.withValues(alpha: 0.45),
      blurRadius: blur,
      spreadRadius: 0.8,
    ),
    BoxShadow(
      color: color.withValues(alpha: 0.18),
      blurRadius: blur * 1.8,
      spreadRadius: 2,
    ),
  ];

  static Color suitColor(String? name) => switch (name) {
    'red' => cardRed,
    'blue' => cardBlue,
    'green' => cardGreen,
    'yellow' => cardYellow,
    _ => electric,
  };

  static ThemeData dark() {
    final base = ColorScheme.fromSeed(
      seedColor: electric,
      brightness: Brightness.dark,
      primary: electric,
      secondary: violet,
      surface: const Color(0xFF0C1228),
      error: danger,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: base.copyWith(
        surface: const Color(0xFF0C1228),
        onSurface: text,
        onSurfaceVariant: textDim,
      ),
      scaffoldBackgroundColor: navy,
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 48,
          fontWeight: FontWeight.w900,
          letterSpacing: 10,
          height: 1.05,
          color: text,
        ),
        headlineMedium: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w800,
          letterSpacing: 3,
          color: text,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: text,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: text,
        ),
        bodySmall: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.4,
          color: textDim,
        ),
        labelLarge: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.6,
          color: text,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: navyDeep.withValues(alpha: 0.9),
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
          borderSide: const BorderSide(color: electric, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: danger),
        ),
      ),
    );
  }
}
