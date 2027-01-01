import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Colour tokens from `docs/DESIGN.md`.
@immutable
class Tokens extends ThemeExtension<Tokens> {
  const Tokens({
    required this.ground,
    required this.surface,
    required this.line,
    required this.ink,
    required this.inkSoft,
    required this.primary,
    required this.onPrimary,
    required this.accent,
    required this.stone,
    required this.stoneAlt,
    required this.joint,
  });

  final Color ground;
  final Color surface;
  final Color line;
  final Color ink;
  final Color inkSoft;
  final Color primary;
  final Color onPrimary;
  final Color accent;

  /// The two alternating courses of the arch, and the joint between them.
  final Color stone;
  final Color stoneAlt;
  final Color joint;

  static const light = Tokens(
    ground: Color(0xFFF1F3F1),
    surface: Color(0xFFFFFFFF),
    line: Color(0xFFD9DEDC),
    ink: Color(0xFF14213A),
    inkSoft: Color(0xFF5A667B),
    primary: Color(0xFF22437F),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFFB9602F),
    stone: Color(0xFFFCFDFB),
    stoneAlt: Color(0xFFE1E6E3),
    joint: Color(0xFFCDD4D1),
  );

  static const dark = Tokens(
    ground: Color(0xFF0B1322),
    surface: Color(0xFF131E33),
    line: Color(0xFF22304B),
    ink: Color(0xFFE9EDF5),
    inkSoft: Color(0xFF93A1BA),
    primary: Color(0xFF9DB9EE),
    onPrimary: Color(0xFF0B1322),
    accent: Color(0xFFE8A06A),
    stone: Color(0xFF1D2A45),
    stoneAlt: Color(0xFF121C30),
    joint: Color(0xFF0B1322),
  );

  static Tokens of(BuildContext context) =>
      Theme.of(context).extension<Tokens>()!;

  @override
  Tokens copyWith() => this;

  @override
  Tokens lerp(Tokens? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return Tokens(
      ground: mix(ground, other.ground),
      surface: mix(surface, other.surface),
      line: mix(line, other.line),
      ink: mix(ink, other.ink),
      inkSoft: mix(inkSoft, other.inkSoft),
      primary: mix(primary, other.primary),
      onPrimary: mix(onPrimary, other.onPrimary),
      accent: mix(accent, other.accent),
      stone: mix(stone, other.stone),
      stoneAlt: mix(stoneAlt, other.stoneAlt),
      joint: mix(joint, other.joint),
    );
  }
}

/// Interface text. Weight goes through the variable axis only: asking for a
/// heavier [FontWeight] as well would add synthetic bold on top of it.
TextStyle uiText(
  double size, {
  double weight = 400,
  Color? color,
  double height = 1.5,
}) => TextStyle(
  fontFamily: 'ReadexPro',
  fontFamilyFallback: const ['Amiri'],
  fontSize: size,
  fontWeight: FontWeight.w400,
  fontVariations: [FontVariation('wght', weight)],
  height: height,
  letterSpacing: 0,
  leadingDistribution: TextLeadingDistribution.even,
  color: color,
);

/// Dhikr text. The line height leaves room for stacked tashkeel.
TextStyle dhikrText(double size, {Color? color, double height = 1.9}) =>
    TextStyle(
      fontFamily: 'Amiri',
      fontFamilyFallback: const ['ReadexPro'],
      fontSize: size,
      fontWeight: FontWeight.w400,
      height: height,
      letterSpacing: 0,
      leadingDistribution: TextLeadingDistribution.even,
      color: color,
    );

abstract final class Insets {
  static const page = 20.0;
  static const radius = 14.0;

  /// Widest a column of text may grow.
  static const measure = 640.0;
  static const wide = 840.0;
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final t = dark ? Tokens.dark : Tokens.light;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: t.primary,
    onPrimary: t.onPrimary,
    secondary: t.accent,
    onSecondary: dark ? t.ground : Colors.white,
    error: t.accent,
    onError: Colors.white,
    surface: t.surface,
    onSurface: t.ink,
    onSurfaceVariant: t.inkSoft,
    surfaceContainerHighest: t.line,
    outline: t.line,
    outlineVariant: t.line,
    surfaceTint: Colors.transparent,
  );
  final text = TextTheme(
    displaySmall: uiText(32, weight: 600, color: t.ink),
    headlineMedium: uiText(26, weight: 600, color: t.ink),
    headlineSmall: uiText(22, weight: 600, color: t.ink),
    titleLarge: uiText(20, weight: 600, color: t.ink),
    titleMedium: uiText(16, weight: 500, color: t.ink),
    titleSmall: uiText(14, weight: 500, color: t.ink),
    bodyLarge: uiText(16, color: t.ink),
    bodyMedium: uiText(15, color: t.ink),
    bodySmall: uiText(13, color: t.inkSoft),
    labelLarge: uiText(15, weight: 500, color: t.ink),
    labelMedium: uiText(13, weight: 500, color: t.inkSoft),
    labelSmall: uiText(12, weight: 500, color: t.inkSoft),
  );
  const buttonSize = Size(48, 52);
  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(Insets.radius),
  );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: t.ground,
    canvasColor: t.ground,
    fontFamily: 'ReadexPro',
    fontFamilyFallback: const ['Amiri'],
    textTheme: text,
    extensions: [t],
    splashFactory: InkRipple.splashFactory,
    splashColor: t.primary.withValues(alpha: .08),
    highlightColor: t.primary.withValues(alpha: .05),
    hoverColor: t.primary.withValues(alpha: .05),
    focusColor: t.primary.withValues(alpha: .12),
    dividerTheme: DividerThemeData(color: t.line, thickness: 1, space: 1),
    iconTheme: IconThemeData(color: t.ink, size: 24),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: buttonSize,
        padding: const EdgeInsets.symmetric(horizontal: 22),
        shape: buttonShape,
        elevation: 0,
        textStyle: uiText(15, weight: 600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: buttonSize,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        shape: buttonShape,
        side: BorderSide(color: t.line),
        foregroundColor: t.ink,
        textStyle: uiText(15, weight: 500),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: buttonShape,
        foregroundColor: t.primary,
        textStyle: uiText(14, weight: 600),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: t.ink,
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? t.onPrimary : t.inkSoft,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? t.primary : t.surface,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? t.primary : t.inkSoft,
      ),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: t.primary,
      inactiveTrackColor: t.line,
      thumbColor: t.primary,
      overlayColor: t.primary.withValues(alpha: .12),
      trackHeight: 3,
      activeTickMarkColor: Colors.transparent,
      inactiveTickMarkColor: Colors.transparent,
      showValueIndicator: ShowValueIndicator.never,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: t.ink,
      contentTextStyle: uiText(14, color: t.ground),
      behavior: SnackBarBehavior.floating,
      shape: buttonShape,
      width: 320,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: t.ink,
        borderRadius: BorderRadius.circular(8),
      ),
      textStyle: uiText(12, color: t.ground),
      waitDuration: const Duration(milliseconds: 500),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: t.surface,
      dialBackgroundColor: t.ground,
      dayPeriodColor: WidgetStateColor.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? t.primary
            : t.primary.withValues(alpha: 0),
      ),
      dayPeriodTextColor: WidgetStateColor.resolveWith(
        (s) => s.contains(WidgetState.selected) ? t.onPrimary : t.inkSoft,
      ),
      hourMinuteTextStyle: uiText(44, weight: 400, height: 1.2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: t.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: uiText(18, weight: 600, color: t.ink),
      contentTextStyle: uiText(15, color: t.ink),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: t.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: t.ground,
      foregroundColor: t.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: uiText(17, weight: 600, color: t.ink),
      systemOverlayStyle:
          (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
              .copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: t.ground,
              ),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
        TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
      },
    ),
  );
}
