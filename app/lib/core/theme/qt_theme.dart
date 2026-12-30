import 'package:material_ui/material_ui.dart';
import 'package:qingtu_app/core/theme/qt_colors.dart';

/// Custom theme extension carrying QingTu semantic tokens, radii, and soft shadows.
@immutable
class QtThemeExtension extends ThemeExtension<QtThemeExtension> {
  const QtThemeExtension({
    required this.canvas,
    required this.border,
    required this.ink,
    required this.inkSub,
    required this.tint100,
    required this.cardRadius,
    required this.pillRadius,
    required this.cardShadow,
  });

  static const QtThemeExtension light = QtThemeExtension(
    canvas: QtColors.canvas,
    border: QtColors.border,
    ink: QtColors.ink,
    inkSub: QtColors.inkSub,
    tint100: QtColors.tint100,
    cardRadius: 18,
    pillRadius: 999,
    cardShadow: QtColors.cardShadow,
  );

  final Color canvas;
  final Color border;
  final Color ink;
  final Color inkSub;
  final Color tint100;
  final double cardRadius;
  final double pillRadius;
  final List<BoxShadow> cardShadow;

  @override
  QtThemeExtension copyWith({
    Color? canvas,
    Color? border,
    Color? ink,
    Color? inkSub,
    Color? tint100,
    double? cardRadius,
    double? pillRadius,
    List<BoxShadow>? cardShadow,
  }) {
    return QtThemeExtension(
      canvas: canvas ?? this.canvas,
      border: border ?? this.border,
      ink: ink ?? this.ink,
      inkSub: inkSub ?? this.inkSub,
      tint100: tint100 ?? this.tint100,
      cardRadius: cardRadius ?? this.cardRadius,
      pillRadius: pillRadius ?? this.pillRadius,
      cardShadow: cardShadow ?? this.cardShadow,
    );
  }

  @override
  QtThemeExtension lerp(ThemeExtension<QtThemeExtension>? other, double t) {
    if (other is! QtThemeExtension) return this;
    return QtThemeExtension(
      canvas: Color.lerp(canvas, other.canvas, t) ?? canvas,
      border: Color.lerp(border, other.border, t) ?? border,
      ink: Color.lerp(ink, other.ink, t) ?? ink,
      inkSub: Color.lerp(inkSub, other.inkSub, t) ?? inkSub,
      tint100: Color.lerp(tint100, other.tint100, t) ?? tint100,
      cardRadius: cardRadius + (other.cardRadius - cardRadius) * t,
      pillRadius: pillRadius + (other.pillRadius - pillRadius) * t,
      cardShadow: t < 0.5 ? cardShadow : other.cardShadow,
    );
  }
}

ThemeData buildQtLightTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: QtColors.primary,
    primary: QtColors.primary,
    secondary: QtColors.primary400,
    surface: QtColors.surface,
    error: QtColors.danger,
  );

  return ThemeData(
    useMaterial3: true,
    fontFamily: 'PingFang SC',
    fontFamilyFallback: const [
      'PingFang SC',
      'Hiragino Sans GB',
      'SF Pro Display',
      'Microsoft YaHei',
      'Noto Sans CJK SC',
      'sans-serif',
    ],
    colorScheme: scheme,
    scaffoldBackgroundColor: QtColors.canvas,
    appBarTheme: const AppBarTheme(
      backgroundColor: QtColors.canvas,
      foregroundColor: QtColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        color: QtColors.ink,
      ),
    ),
    textTheme: const TextTheme(
      headlineMedium: TextStyle(
        fontSize: 27,
        fontWeight: FontWeight.w800,
        color: QtColors.ink,
        letterSpacing: -0.6,
        height: 1.24,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: QtColors.ink,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: QtColors.ink,
      ),
      bodyMedium: TextStyle(
        fontSize: 14.5,
        color: QtColors.ink,
        height: 1.55,
      ),
      bodySmall: TextStyle(
        fontSize: 13,
        color: QtColors.inkSub,
        height: 1.45,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: QtColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size(44, 48),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: QtColors.blue700,
        minimumSize: const Size(44, 46),
        side: const BorderSide(color: QtColors.blue200),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: QtColors.blue500,
      inactiveTrackColor: QtColors.blue100,
      thumbColor: Colors.white,
      overlayColor: Color(0x2238A3F1),
      trackHeight: 6,
      thumbShape: RoundSliderThumbShape(enabledThumbRadius: 10),
    ),
    extensions: const <ThemeExtension<dynamic>>[
      QtThemeExtension.light,
    ],
  );
}
