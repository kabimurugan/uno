import 'package:material_ui/material_ui.dart';

/// High-class 2D lounge design tokens — sculpted obsidian slate, burnished gold, and rich felt.
abstract final class AppTheme {
  static const brand = 'VOLT';

  // Studio dark slate / obsidian surfaces (non-neon)
  static const navy = Color(0xFF10151F);
  static const navyDeep = Color(0xFF0A0D14);
  static const navyPanel = Color(0xF01A2130);
  static const glass = Color(0xEB1B2333);
  static const glassBright = Color(0xF5252F44);
  static const bevelTop = Color(0xFF3A4660);

  // Luxury 2D card table materials
  static const tableFelt = Color(0xFF12362B);
  static const tableFeltInner = Color(0xFF1A4B3B);
  static const tableWood = Color(0xFF2C1D16);
  static const tableWoodDark = Color(0xFF19100B);

  // Burnished gold, emerald & crisp UI accents (kept symbol-compatible)
  static const electric = Color(0xFFE6B64E); // Burnished Gold primary accent
  static const electricSoft = Color(0xFFF6D98B); // Champagne Gold highlight
  static const gold = Color(0xFFF2C14E);
  static const goldDeep = Color(0xFFB57C18);
  static const violet = Color(0xFF3C6CE0); // Royal Sapphire secondary accent
  static const violetSoft = Color(0xFF8FB0FF);
  static const emerald = Color(0xFF2DBE7B);
  static const danger = Color(0xFFD93B4E);
  static const dangerDark = Color(0xFF941B2B);
  static const warn = Color(0xFFE89A28);
  static const text = Color(0xFFF5F7FA);
  static const textDim = Color(0xFF9CA7BC);
  static const outline = Color(0x408A9BB8);

  // Satin 2D card colours (rich, readable, high-contrast)
  static const cardRed = Color(0xFFD92E2E);
  static const cardRedDark = Color(0xFF991616);
  static const cardBlue = Color(0xFF1E6FD9);
  static const cardBlueDark = Color(0xFF0E4594);
  static const cardGreen = Color(0xFF239649);
  static const cardGreenDark = Color(0xFF135C2B);
  static const cardYellow = Color(0xFFEBA015);
  static const cardYellowDark = Color(0xFFB36E04);
  static const cardWildA = Color(0xFF191E2B);
  static const cardWildB = Color(0xFF2B344A);
  static const cardFace = Color(0xFFFCFBF7);
  static const cardRim = Color(0xFFF7F4EC);
  static const cardInk = Color(0xFF141824);
  static const cardBackA = Color(0xFF141B2B);
  static const cardBackB = Color(0xFF1E2942);
  static const cardBackC = Color(0xFF101522);

  static const spaceXs = 4.0;
  static const spaceSm = 8.0;
  static const spaceMd = 16.0;
  static const spaceLg = 24.0;
  static const spaceXl = 32.0;

  static const radiusSm = 8.0;
  static const radiusMd = 12.0;
  static const radiusLg = 16.0;
  static const radiusPill = 999.0;

  static const cardAspect = 5 / 7;
  static const cardRadius = 11.0;
  static const cardMinWidth = 48.0;

  static const durFast = Duration(milliseconds: 110);
  static const durNormal = Duration(milliseconds: 240);
  static const durSlow = Duration(milliseconds: 420);
  static const durEnter = Duration(milliseconds: 480);
  static const curveSnap = Curves.easeOutBack;
  static const curveSoft = Curves.easeInOutCubic;
  static const curveSpring = Curves.elasticOut;

  /// Soft elevated shadow & subtle rim highlight (no harsh neon bloom).
  static List<BoxShadow> neonGlow(Color color, {double blur = 14}) => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.45),
      blurRadius: blur * 0.9,
      offset: const Offset(0, 4),
    ),
    BoxShadow(
      color: color.withValues(alpha: 0.24),
      blurRadius: blur,
      spreadRadius: 0.5,
    ),
  ];

  static Color suitColor(String? name) => switch (name) {
    'red' => cardRed,
    'blue' => cardBlue,
    'green' => cardGreen,
    'yellow' => cardYellow,
    _ => gold,
  };

  static (Color light, Color dark) suitGradient(String? name) => switch (name) {
    'red' => (cardRed, cardRedDark),
    'blue' => (cardBlue, cardBlueDark),
    'green' => (cardGreen, cardGreenDark),
    'yellow' => (cardYellow, cardYellowDark),
    _ => (cardWildB, cardWildA),
  };

  static String suitLabel(String? name) => switch (name) {
    'red' => 'RED',
    'blue' => 'BLUE',
    'green' => 'GREEN',
    'yellow' => 'YELLOW',
    _ => 'WILD',
  };

  static const List<(Color color, IconData icon)> avatars = [
    (gold, Icons.workspace_premium_rounded),
    (violet, Icons.shield_rounded),
    (emerald, Icons.casino_rounded),
    (cardRed, Icons.local_fire_department_rounded),
    (cardBlue, Icons.diamond_rounded),
    (warn, Icons.military_tech_rounded),
    (cardGreen, Icons.psychology_rounded),
    (electricSoft, Icons.star_rounded),
  ];

  static ThemeData dark() {
    final base = ColorScheme.fromSeed(
      seedColor: gold,
      brightness: Brightness.dark,
      primary: gold,
      secondary: violet,
      surface: const Color(0xFF1A2130),
      error: danger,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: base.copyWith(
        surface: const Color(0xFF1A2130),
        onSurface: text,
        onSurfaceVariant: textDim,
      ),
      scaffoldBackgroundColor: navy,
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 44,
          fontWeight: FontWeight.w900,
          letterSpacing: 6,
          height: 1.05,
          color: text,
        ),
        headlineMedium: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2,
          color: text,
        ),
        titleMedium: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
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
          letterSpacing: 0.25,
          color: textDim,
        ),
        labelLarge: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.0,
          color: text,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF0E131D),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: spaceMd,
          vertical: spaceSm + 4,
        ),
        hintStyle: const TextStyle(color: textDim),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: bevelTop),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: bevelTop),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: gold, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: danger),
        ),
      ),
    );
  }
}
