/// Platform-supplied Material You tonal palettes.
///
/// Each palette contains 13 opaque ARGB colors ordered by ascending Material
/// tone: 0, 10, 20, 30, 40, 50, 60, 70, 80, 90, 95, 99, and 100.
final class DynamicColorPalettes {
  DynamicColorPalettes({
    required List<int> primary,
    required List<int> secondary,
    required List<int> tertiary,
    required List<int> neutral,
    required List<int> neutralVariant,
  })  : primary = _validated(primary, 'primary'),
        secondary = _validated(secondary, 'secondary'),
        tertiary = _validated(tertiary, 'tertiary'),
        neutral = _validated(neutral, 'neutral'),
        neutralVariant = _validated(neutralVariant, 'neutralVariant');

  static const List<int> tones = <int>[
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
  ];

  final List<int> primary;
  final List<int> secondary;
  final List<int> tertiary;
  final List<int> neutral;
  final List<int> neutralVariant;

  static List<int> _validated(List<int> colors, String name) {
    if (colors.length != tones.length) {
      throw ArgumentError.value(
        colors.length,
        name,
        'must contain ${tones.length} tonal colors',
      );
    }
    for (final color in colors) {
      if (color < 0 || color > 0xFFFFFFFF || (color >> 24) != 0xFF) {
        throw ArgumentError.value(
          color,
          name,
          'must contain only opaque ARGB colors',
        );
      }
    }
    return List<int>.unmodifiable(colors);
  }
}

/// Reads the host platform's current wallpaper-derived tonal palettes.
abstract interface class DynamicColorSource {
  /// Returns `null` when dynamic color is unsupported or unavailable.
  Future<DynamicColorPalettes?> readPalettes();
}

/// Fallback source for platforms without wallpaper-based color extraction.
final class UnsupportedDynamicColorSource implements DynamicColorSource {
  const UnsupportedDynamicColorSource();

  @override
  Future<DynamicColorPalettes?> readPalettes() async => null;
}
