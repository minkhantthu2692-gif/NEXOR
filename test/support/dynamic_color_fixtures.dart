import 'package:universal_document_studio/core/theme/dynamic_color.dart';

List<int> _tones(int base) {
  return List<int>.generate(
    DynamicColorPalettes.tones.length,
    (index) => 0xFF000000 | (base + index),
  );
}

DynamicColorPalettes testDynamicColorPalettes() {
  return DynamicColorPalettes(
    primary: _tones(0x001000),
    secondary: _tones(0x002000),
    tertiary: _tones(0x003000),
    neutral: _tones(0x004000),
    neutralVariant: _tones(0x005000),
  );
}

Map<String, Object?> testDynamicColorPayload() {
  final palettes = testDynamicColorPalettes();
  return <String, Object?>{
    'primary': palettes.primary,
    'secondary': palettes.secondary,
    'tertiary': palettes.tertiary,
    'neutral': palettes.neutral,
    'neutralVariant': palettes.neutralVariant,
  };
}
