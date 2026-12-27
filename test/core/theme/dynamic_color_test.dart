import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/core/theme/dynamic_color.dart';

import '../../support/dynamic_color_fixtures.dart';

void main() {
  group('DynamicColorPalettes', () {
    test('stores unmodifiable tonal palettes', () {
      final palettes = testDynamicColorPalettes();
      const tones = DynamicColorPalettes.tones;

      expect(tones, <int>[
        0,
        10,
        20,
        30,
        40,
        50,
        60,
        70,
        80,
        90,
        95,
        99,
        100,
      ]);
      expect(palettes.primary, hasLength(tones.length));
      expect(
        () => palettes.primary.add(0xFF123456),
        throwsUnsupportedError,
      );
    });

    test('rejects palettes with the wrong number of tones', () {
      expect(
        () => DynamicColorPalettes(
          primary: <int>[0xFF000000],
          secondary: testDynamicColorPalettes().secondary,
          tertiary: testDynamicColorPalettes().tertiary,
          neutral: testDynamicColorPalettes().neutral,
          neutralVariant: testDynamicColorPalettes().neutralVariant,
        ),
        throwsArgumentError,
      );
    });

    test('rejects translucent or out-of-range colors', () {
      final valid = testDynamicColorPalettes();
      for (final invalid in <int>[0x00100000, 0x1FF123456, -1]) {
        expect(
          () => DynamicColorPalettes(
            primary: <int>[invalid, ...valid.primary.skip(1)],
            secondary: valid.secondary,
            tertiary: valid.tertiary,
            neutral: valid.neutral,
            neutralVariant: valid.neutralVariant,
          ),
          throwsArgumentError,
        );
      }
    });
  });

  test('UnsupportedDynamicColorSource reports no dynamic palettes', () async {
    expect(await const UnsupportedDynamicColorSource().readPalettes(), isNull);
  });
}
