import 'package:material_ui/material_ui.dart';

/// StashNote color tokens.
///
/// The palette is a calm ink-indigo accent on warm, soft neutrals. Every
/// role is hand-tuned (not generated from a seed) so surfaces stay neutral
/// instead of picking up an accent tint. Text/background pairs meet WCAG AA
/// (4.5:1); this is enforced by `test/core/theme/app_colors_test.dart`.
///
/// Widgets must read colors from `Theme.of(context).colorScheme`, never from
/// this class directly. This class exists to build the themes.
abstract final class AppColors {
  /// Light color scheme.
  static const ColorScheme light = ColorScheme(
    brightness: Brightness.light,
    // Accent: ink indigo.
    primary: Color(0xFF3F4FB5),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFE2E5FA),
    onPrimaryContainer: Color(0xFF18215E),
    // Secondary: slate, for quiet emphasis (chips, tonal buttons).
    secondary: Color(0xFF59627A),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFE3E6EE),
    onSecondaryContainer: Color(0xFF1D2433),
    // Tertiary: muted amber, reserved for favorites/highlights.
    tertiary: Color(0xFF855600),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFFBE5C0),
    onTertiaryContainer: Color(0xFF2B1B00),
    error: Color(0xFFB3261E),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFADEDB),
    onErrorContainer: Color(0xFF410E0B),
    // Soft warm neutrals.
    surface: Color(0xFFF7F7F4),
    onSurface: Color(0xFF1B1C1E),
    onSurfaceVariant: Color(0xFF5B5E66),
    surfaceDim: Color(0xFFDCDCD7),
    surfaceBright: Color(0xFFFBFBF9),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF2F2EE),
    surfaceContainer: Color(0xFFECECE8),
    surfaceContainerHigh: Color(0xFFE6E6E2),
    surfaceContainerHighest: Color(0xFFE0E0DB),
    outline: Color(0xFF8A8C93),
    outlineVariant: Color(0xFFDDDDD8),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFF2F3033),
    onInverseSurface: Color(0xFFF2F1EE),
    inversePrimary: Color(0xFFB9C2FF),
    // Transparent tint keeps elevated surfaces neutral.
    surfaceTint: Color(0x00000000),
  );

  /// Dark color scheme.
  static const ColorScheme dark = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFB6BFFF),
    onPrimary: Color(0xFF1A2470),
    primaryContainer: Color(0xFF2E3B94),
    onPrimaryContainer: Color(0xFFDFE2FF),
    secondary: Color(0xFFC0C7D8),
    onSecondary: Color(0xFF2A303F),
    secondaryContainer: Color(0xFF3B4253),
    onSecondaryContainer: Color(0xFFDCE2F3),
    tertiary: Color(0xFFF0BD63),
    onTertiary: Color(0xFF452B00),
    tertiaryContainer: Color(0xFF5F3F00),
    onTertiaryContainer: Color(0xFFFFDDAE),
    error: Color(0xFFF2B8B5),
    onError: Color(0xFF601410),
    errorContainer: Color(0xFF8C1D18),
    onErrorContainer: Color(0xFFF9DEDC),
    surface: Color(0xFF121314),
    onSurface: Color(0xFFE4E4E6),
    onSurfaceVariant: Color(0xFFA9ACB4),
    surfaceDim: Color(0xFF121314),
    surfaceBright: Color(0xFF38393C),
    surfaceContainerLowest: Color(0xFF0D0E0F),
    surfaceContainerLow: Color(0xFF1A1B1D),
    surfaceContainer: Color(0xFF1E1F21),
    surfaceContainerHigh: Color(0xFF28292C),
    surfaceContainerHighest: Color(0xFF333437),
    outline: Color(0xFF7A7D85),
    outlineVariant: Color(0xFF36383C),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFFE4E4E6),
    onInverseSurface: Color(0xFF2F3033),
    inversePrimary: Color(0xFF3F4FB5),
    surfaceTint: Color(0x00000000),
  );
}
