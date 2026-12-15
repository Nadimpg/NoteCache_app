import 'package:material_ui/material_ui.dart';

/// Spacing scale on a 4 dp grid. Use these instead of raw numbers.
abstract final class AppSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;

  /// Minimum touch target (Material / Android accessibility guideline).
  static const double minTouchTarget = 48;

  /// Height of primary buttons and text fields.
  static const double controlHeight = 52;

  /// Readable content width on tablets and landscape.
  static const double maxContentWidth = 720;

  /// Width cap for centered messages (empty, error states).
  static const double maxMessageWidth = 360;
}

/// Corner radii.
abstract final class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 28;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlAll = BorderRadius.all(Radius.circular(xl));
}

/// Motion tokens. Keep animations short and subtle.
abstract final class AppMotion {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration medium = Duration(milliseconds: 250);
  static const Duration slow = Duration(milliseconds: 400);

  static const Curve enter = Easing.emphasizedDecelerate;
  static const Curve exit = Easing.emphasizedAccelerate;
  static const Curve standard = Easing.standard;

  /// Returns [duration], or [Duration.zero] when the user asked the system
  /// to reduce motion.
  static Duration of(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}

/// Material 3 window size classes.
enum WindowSize { compact, medium, expanded }

/// Breakpoints and responsive helpers.
abstract final class AppBreakpoints {
  static const double medium = 600;
  static const double expanded = 840;

  static WindowSize windowSizeOf(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= expanded) return WindowSize.expanded;
    if (width >= medium) return WindowSize.medium;
    return WindowSize.compact;
  }

  /// Horizontal page padding for the current window size.
  static double pagePaddingOf(BuildContext context) =>
      switch (windowSizeOf(context)) {
        WindowSize.compact => AppSpacing.lg,
        WindowSize.medium => AppSpacing.xl,
        WindowSize.expanded => AppSpacing.xxl,
      };
}
