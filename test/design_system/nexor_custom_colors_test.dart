import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/core/theme/color_palettes.dart';
import 'package:universal_document_studio/design_system/design_system.dart';

void main() {
  group('NexorCustomColors', () {
    test('light scheme derives from the palette seed color', () {
      final palette = ColorPalettes.byId('blue');
      final scheme = NexorCustomColors.light(palette);
      final expected = ColorScheme.fromSeed(
        seedColor: Color(palette.seedColor),
        brightness: Brightness.light,
      );

      expect(scheme.brightness, Brightness.light);
      expect(scheme.primary, expected.primary);
      expect(scheme.secondary, expected.secondary);
      expect(scheme.tertiary, expected.tertiary);
      expect(scheme.surface, expected.surface);
    });

    test('dark scheme derives from the palette seed color', () {
      final palette = ColorPalettes.byId('green');
      final scheme = NexorCustomColors.dark(palette);
      final expected = ColorScheme.fromSeed(
        seedColor: Color(palette.seedColor),
        brightness: Brightness.dark,
      );

      expect(scheme.brightness, Brightness.dark);
      expect(scheme.primary, expected.primary);
      expect(scheme.secondary, expected.secondary);
      expect(scheme.surface, expected.surface);
      expect(scheme.primary, isNot(NexorCustomColors.light(palette).primary));
    });

    test('different palettes produce different primary roles', () {
      final blue = NexorCustomColors.light(ColorPalettes.byId('blue'));
      final green = NexorCustomColors.light(ColorPalettes.byId('green'));

      expect(blue.primary, isNot(green.primary));
    });

    test('NexorTheme consumes custom light and dark schemes', () {
      final palette = ColorPalettes.byId('coral');
      final light = NexorCustomColors.light(palette);
      final dark = NexorCustomColors.dark(palette);

      final lightTheme = NexorTheme.light(colorScheme: light);
      final darkTheme = NexorTheme.dark(colorScheme: dark);

      expect(lightTheme.colorScheme, same(light));
      expect(darkTheme.colorScheme, same(dark));
      expect(lightTheme.scaffoldBackgroundColor, light.surface);
      expect(darkTheme.scaffoldBackgroundColor, dark.surface);
    });
  });
}
