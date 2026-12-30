import 'package:material_ui/material_ui.dart';

/// Full Glacier light-blue design tokens aligned 1:1 with prototype styles.css.
abstract final class QtColors {
  // === 8-Step Glacier Light-Blue Palette ===
  static const Color blue50 = Color(0xFFF2F9FF);
  static const Color blue100 = Color(0xFFE2F2FE);
  static const Color blue200 = Color(0xFFBFE3FD);
  static const Color blue300 = Color(0xFF87CCFA);
  static const Color blue400 = Color(0xFF55B4F6);
  static const Color blue500 = Color(0xFF38A3F1);
  static const Color blue600 = Color(0xFF1F87D8);
  static const Color blue700 = Color(0xFF156CB3);

  // Backwards-compatible aliases
  static const Color primary = blue500;
  static const Color primary400 = blue400;
  static const Color primary600 = blue600;
  static const Color tint100 = blue100;

  // === Neutrals & Surfaces ===
  static const Color canvas = Color(0xFFF5FAFE);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSoft = Color(0xFFF8FBFE);
  static const Color border = Color(0xFFE5EFF8);
  static const Color borderHairline = Color(0x1A1F87D8);

  // === Typography Ink ===
  static const Color ink = Color(0xFF152C42);
  static const Color inkSub = Color(0xFF5B748B);
  static const Color inkTertiary = Color(0xFF91A6BA);

  // === Semantic Node Category Tints & Donut Chart Colors ===
  static const Color sightBg = Color(0xFFE7F5FF);
  static const Color sightFg = Color(0xFF1C82D4);
  static const Color sightChart = Color(0xFF38A3F1);

  static const Color foodBg = Color(0xFFFFF5E8);
  static const Color foodFg = Color(0xFFC87114);
  static const Color foodChart = Color(0xFFF4A950);

  static const Color transitBg = Color(0xFFEAF8F4);
  static const Color transitFg = Color(0xFF138A72);
  static const Color transitChart = Color(0xFF46C2A8);

  static const Color stayBg = Color(0xFFF1F0FF);
  static const Color stayFg = Color(0xFF6457C9);
  static const Color stayChart = Color(0xFF9489F0);

  // === Status Feedback ===
  static const Color success = Color(0xFF138A72);
  static const Color warning = Color(0xFFC87114);
  static const Color danger = Color(0xFFD94848);
  static const Color dangerBg = Color(0xFFFFF0F0);

  // === Gradients ===
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF56B8FA), Color(0xFF319CEE)],
  );

  static const LinearGradient orbGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF62C0FA), Color(0xFF2C96EA)],
  );

  static const LinearGradient headerCardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFFFFF), Color(0xFFEFF7FE)],
  );

  static const LinearGradient welcomeBgGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0.0, 0.44, 1.0],
    colors: [Color(0xFFE8F5FF), Color(0xFFF4FAFF), Color(0xFFFFFFFF)],
  );

  // === Elevation Shadows ===
  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x1A1F87D8),
      blurRadius: 24,
      spreadRadius: -8,
      offset: Offset(0, 8),
    ),
    BoxShadow(
      color: Color(0x0A152C42),
      blurRadius: 3,
      offset: Offset(0, 1),
    ),
  ];

  static const List<BoxShadow> floatShadow = [
    BoxShadow(
      color: Color(0x5C38A3F1),
      blurRadius: 32,
      spreadRadius: -8,
      offset: Offset(0, 12),
    ),
    BoxShadow(
      color: Color(0x2938A3F1),
      blurRadius: 6,
      offset: Offset(0, 2),
    ),
  ];
}
