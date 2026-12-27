import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/core/theme/color_palettes.dart';

void main() {
  group('ColorPalettes', () {
    test('defines 20 unique built-in palettes with opaque seed colors', () {
      expect(ColorPalettes.builtIn, hasLength(20));
      final ids = ColorPalettes.builtIn.map((palette) => palette.id).toSet();
      final names =
          ColorPalettes.builtIn.map((palette) => palette.name).toSet();

      expect(ids, hasLength(ColorPalettes.builtIn.length));
      expect(names, hasLength(ColorPalettes.builtIn.length));
      for (final palette in ColorPalettes.builtIn) {
        expect(palette.id, isNotEmpty);
        expect(palette.name, isNotEmpty);
        expect(palette.seedColor >> 24, 0xFF);
      }
    });

    test('default palette exists and is the NEXOR brand purple', () {
      expect(ColorPalettes.isKnown(ColorPalettes.defaultPaletteId), isTrue);
      final palette = ColorPalettes.byId(ColorPalettes.defaultPaletteId);

      expect(palette.id, ColorPalettes.defaultPaletteId);
      expect(palette.name, 'Purple');
      expect(palette.seedColor, 0xFF6750A4);
    });

    test('byId resolves known palettes and falls back to the default', () {
      expect(ColorPalettes.byId('blue').name, 'Blue');
      expect(ColorPalettes.isKnown('blue'), isTrue);
      expect(ColorPalettes.isKnown('unknown'), isFalse);
      expect(
        ColorPalettes.byId('unknown'),
        ColorPalettes.byId(ColorPalettes.defaultPaletteId),
      );
    });
  });
}
