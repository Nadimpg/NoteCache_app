import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stash_note/core/theme/app_colors.dart';

/// WCAG 2.x contrast ratio between two opaque colors.
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  const textMin = 4.5; // WCAG AA, normal text
  const uiMin = 3.0; // WCAG 1.4.11, non-text UI (borders, icons)

  for (final (name, s) in [
    ('light', AppColors.light),
    ('dark', AppColors.dark),
  ]) {
    group('$name scheme', () {
      final surfaces = {
        'surface': s.surface,
        'surfaceContainerLowest': s.surfaceContainerLowest,
        'surfaceContainerLow': s.surfaceContainerLow,
        'surfaceContainer': s.surfaceContainer,
        'surfaceContainerHigh': s.surfaceContainerHigh,
        'surfaceContainerHighest': s.surfaceContainerHighest,
      };

      test('text on every surface meets AA', () {
        for (final MapEntry(key: bgName, value: bg) in surfaces.entries) {
          expect(
            contrast(s.onSurface, bg),
            greaterThanOrEqualTo(textMin),
            reason: 'onSurface on $bgName',
          );
          expect(
            contrast(s.onSurfaceVariant, bg),
            greaterThanOrEqualTo(textMin),
            reason: 'onSurfaceVariant on $bgName',
          );
          expect(
            contrast(s.primary, bg),
            greaterThanOrEqualTo(textMin),
            reason: 'primary (text buttons, links) on $bgName',
          );
          expect(
            contrast(s.error, bg),
            greaterThanOrEqualTo(textMin),
            reason: 'error text on $bgName',
          );
        }
      });

      test('on-color pairs meet AA', () {
        final pairs = {
          'primary': (s.onPrimary, s.primary),
          'primaryContainer': (s.onPrimaryContainer, s.primaryContainer),
          'secondary': (s.onSecondary, s.secondary),
          'secondaryContainer': (s.onSecondaryContainer, s.secondaryContainer),
          'tertiary': (s.onTertiary, s.tertiary),
          'tertiaryContainer': (s.onTertiaryContainer, s.tertiaryContainer),
          'error': (s.onError, s.error),
          'errorContainer': (s.onErrorContainer, s.errorContainer),
          'inverseSurface': (s.onInverseSurface, s.inverseSurface),
          'inversePrimary on inverseSurface': (
            s.inversePrimary,
            s.inverseSurface,
          ),
        };
        for (final MapEntry(key: n, value: (fg, bg)) in pairs.entries) {
          expect(contrast(fg, bg), greaterThanOrEqualTo(textMin), reason: n);
        }
      });

      test('outline is visible against surfaces (3:1)', () {
        expect(contrast(s.outline, s.surface), greaterThanOrEqualTo(uiMin));
        expect(
          contrast(s.outline, s.surfaceContainerLowest),
          greaterThanOrEqualTo(uiMin),
        );
      });

      test('surfaces stay neutral (no accent tint)', () {
        expect(s.surfaceTint.a, 0);
      });
    });
  }
}
