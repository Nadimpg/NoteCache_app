import 'package:material_ui/material_ui.dart';

/// Typography for StashNote.
///
/// Uses the platform font (Roboto on Android) so nothing is downloaded and
/// no font asset is bundled. Large styles use slightly tighter tracking and
/// semibold weights for a crisp, editorial feel; body text keeps generous
/// line height for readability.
///
/// Widgets read styles from `Theme.of(context).textTheme`.
abstract final class AppTextStyles {
  static const TextStyle _base = TextStyle(
    leadingDistribution: TextLeadingDistribution.even,
  );

  static TextTheme textTheme(ColorScheme scheme) {
    final strong = scheme.onSurface;
    final muted = scheme.onSurfaceVariant;

    return TextTheme(
      displayLarge: _base.copyWith(
        fontSize: 52,
        height: 1.12,
        fontWeight: FontWeight.w600,
        letterSpacing: -1.2,
        color: strong,
      ),
      displayMedium: _base.copyWith(
        fontSize: 42,
        height: 1.14,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.9,
        color: strong,
      ),
      displaySmall: _base.copyWith(
        fontSize: 34,
        height: 1.18,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.6,
        color: strong,
      ),
      headlineLarge: _base.copyWith(
        fontSize: 30,
        height: 1.2,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.5,
        color: strong,
      ),
      headlineMedium: _base.copyWith(
        fontSize: 26,
        height: 1.24,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.4,
        color: strong,
      ),
      headlineSmall: _base.copyWith(
        fontSize: 22,
        height: 1.28,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        color: strong,
      ),
      titleLarge: _base.copyWith(
        fontSize: 20,
        height: 1.3,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
        color: strong,
      ),
      titleMedium: _base.copyWith(
        fontSize: 16,
        height: 1.4,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
        color: strong,
      ),
      titleSmall: _base.copyWith(
        fontSize: 14,
        height: 1.4,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        color: strong,
      ),
      bodyLarge: _base.copyWith(
        fontSize: 16,
        height: 1.5,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.1,
        color: strong,
      ),
      bodyMedium: _base.copyWith(
        fontSize: 14,
        height: 1.5,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.15,
        color: strong,
      ),
      bodySmall: _base.copyWith(
        fontSize: 12,
        height: 1.45,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.2,
        color: muted,
      ),
      labelLarge: _base.copyWith(
        fontSize: 15,
        height: 1.35,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        color: strong,
      ),
      labelMedium: _base.copyWith(
        fontSize: 13,
        height: 1.35,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.2,
        color: strong,
      ),
      labelSmall: _base.copyWith(
        fontSize: 11,
        height: 1.35,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.4,
        color: muted,
      ),
    );
  }
}
