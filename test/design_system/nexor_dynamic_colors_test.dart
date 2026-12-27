import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/design_system/design_system.dart';

import '../support/dynamic_color_fixtures.dart';

Color _lerp(Color first, Color second, double fraction) {
  return Color.lerp(first, second, fraction)!;
}

void main() {
  final palettes = testDynamicColorPalettes();
  final primary = palettes.primary;
  final secondary = palettes.secondary;
  final tertiary = palettes.tertiary;
  final neutral = palettes.neutral;
  final neutralVariant = palettes.neutralVariant;

  Color tone(List<int> palette, int index) => Color(palette[index]);

  group('NexorDynamicColors', () {
    test('light scheme maps dynamic tonal palettes to Material 3 roles', () {
      final scheme = NexorDynamicColors.light(palettes);
      final baseline = NexorColors.lightScheme();

      expect(scheme.brightness, Brightness.light);
      expect(scheme.primary, tone(primary, 4));
      expect(scheme.onPrimary, tone(primary, 12));
      expect(scheme.primaryContainer, tone(primary, 9));
      expect(scheme.onPrimaryContainer, tone(primary, 1));
      expect(scheme.secondary, tone(secondary, 4));
      expect(scheme.secondaryContainer, tone(secondary, 9));
      expect(scheme.tertiary, tone(tertiary, 4));
      expect(scheme.tertiaryContainer, tone(tertiary, 9));
      expect(scheme.error, baseline.error);
      expect(scheme.onError, baseline.onError);
      expect(scheme.errorContainer, baseline.errorContainer);
      expect(scheme.onErrorContainer, baseline.onErrorContainer);
      expect(scheme.primaryFixed, tone(primary, 9));
      expect(scheme.primaryFixedDim, tone(primary, 8));
      expect(scheme.onPrimaryFixed, tone(primary, 1));
      expect(scheme.onPrimaryFixedVariant, tone(primary, 3));
      expect(scheme.secondaryFixed, tone(secondary, 9));
      expect(scheme.tertiaryFixed, tone(tertiary, 9));
      expect(scheme.surface, _lerp(tone(neutral, 10), tone(neutral, 11), 0.75));
      expect(scheme.onSurface, tone(neutral, 1));
      expect(scheme.surfaceDim, _lerp(tone(neutral, 8), tone(neutral, 9), 0.7));
      expect(scheme.surfaceBright, scheme.surface);
      expect(scheme.surfaceContainerLowest, tone(neutral, 12));
      expect(
        scheme.surfaceContainerLow,
        _lerp(tone(neutral, 10), tone(neutral, 11), 0.25),
      );
      expect(
        scheme.surfaceContainer,
        _lerp(tone(neutral, 9), tone(neutral, 10), 0.8),
      );
      expect(
        scheme.surfaceContainerHigh,
        _lerp(tone(neutral, 9), tone(neutral, 10), 0.4),
      );
      expect(scheme.surfaceContainerHighest, tone(neutral, 9));
      expect(scheme.onSurfaceVariant, tone(neutralVariant, 3));
      expect(scheme.outline, tone(neutralVariant, 5));
      expect(scheme.outlineVariant, tone(neutralVariant, 8));
      expect(scheme.inverseSurface, tone(neutral, 2));
      expect(scheme.onInverseSurface, tone(neutral, 10));
      expect(scheme.inversePrimary, tone(primary, 8));
      expect(scheme.surfaceTint, tone(primary, 4));
    });

    test('dark scheme maps dynamic tonal palettes to Material 3 roles', () {
      final scheme = NexorDynamicColors.dark(palettes);
      final baseline = NexorColors.darkScheme();

      expect(scheme.brightness, Brightness.dark);
      expect(scheme.primary, tone(primary, 8));
      expect(scheme.onPrimary, tone(primary, 2));
      expect(scheme.primaryContainer, tone(primary, 3));
      expect(scheme.onPrimaryContainer, tone(primary, 9));
      expect(scheme.secondary, tone(secondary, 8));
      expect(scheme.secondaryContainer, tone(secondary, 3));
      expect(scheme.tertiary, tone(tertiary, 8));
      expect(scheme.tertiaryContainer, tone(tertiary, 3));
      expect(scheme.error, baseline.error);
      expect(scheme.onError, baseline.onError);
      expect(scheme.errorContainer, baseline.errorContainer);
      expect(scheme.onErrorContainer, baseline.onErrorContainer);
      expect(scheme.primaryFixed, tone(primary, 9));
      expect(scheme.primaryFixedDim, tone(primary, 8));
      expect(scheme.onPrimaryFixed, tone(primary, 1));
      expect(scheme.onPrimaryFixedVariant, tone(primary, 3));
      expect(scheme.surface, _lerp(tone(neutral, 0), tone(neutral, 1), 0.6));
      expect(scheme.onSurface, tone(neutral, 9));
      expect(scheme.surfaceDim, scheme.surface);
      expect(
        scheme.surfaceBright,
        _lerp(tone(neutral, 2), tone(neutral, 3), 0.4),
      );
      expect(
        scheme.surfaceContainerLowest,
        _lerp(tone(neutral, 0), tone(neutral, 1), 0.4),
      );
      expect(scheme.surfaceContainerLow, tone(neutral, 1));
      expect(
        scheme.surfaceContainer,
        _lerp(tone(neutral, 1), tone(neutral, 2), 0.2),
      );
      expect(
        scheme.surfaceContainerHigh,
        _lerp(tone(neutral, 1), tone(neutral, 2), 0.7),
      );
      expect(
        scheme.surfaceContainerHighest,
        _lerp(tone(neutral, 2), tone(neutral, 3), 0.2),
      );
      expect(scheme.onSurfaceVariant, tone(neutralVariant, 8));
      expect(scheme.outline, tone(neutralVariant, 6));
      expect(scheme.outlineVariant, tone(neutralVariant, 3));
      expect(scheme.inverseSurface, tone(neutral, 9));
      expect(scheme.onInverseSurface, tone(neutral, 2));
      expect(scheme.inversePrimary, tone(primary, 4));
      expect(scheme.surfaceTint, tone(primary, 8));
    });

    test('NexorTheme accepts complete dynamic light and dark schemes', () {
      final lightScheme = NexorDynamicColors.light(palettes);
      final darkScheme = NexorDynamicColors.dark(palettes);

      final lightTheme = NexorTheme.light(colorScheme: lightScheme);
      final darkTheme = NexorTheme.dark(colorScheme: darkScheme);

      expect(lightTheme.colorScheme, same(lightScheme));
      expect(darkTheme.colorScheme, same(darkScheme));
      expect(lightTheme.scaffoldBackgroundColor, lightScheme.surface);
      expect(darkTheme.scaffoldBackgroundColor, darkScheme.surface);
      expect(lightTheme.cardTheme.color, lightScheme.surfaceContainerLow);
      expect(
        darkTheme.dialogTheme.backgroundColor,
        darkScheme.surfaceContainerHigh,
      );
      expect(
        lightTheme.navigationBarTheme.indicatorColor,
        lightScheme.secondaryContainer,
      );
    });
  });
}
