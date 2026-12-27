/// Built-in seed-color palette definitions for the custom color system.
///
/// This is a pure-Dart definition list. UI components must derive previews
/// and schemes from these definitions instead of hardcoding colors.
final class ColorPalette {
  const ColorPalette({
    required this.id,
    required this.name,
    required this.seedColor,
  }) : assert(
          seedColor >= 0 &&
              seedColor <= 0xFFFFFFFF &&
              (seedColor >> 24) == 0xFF,
          'seedColor must be an opaque ARGB color',
        );

  final String id;
  final String name;

  /// Opaque ARGB seed color used to generate Material 3 tonal schemes.
  final int seedColor;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ColorPalette &&
            runtimeType == other.runtimeType &&
            id == other.id &&
            name == other.name &&
            seedColor == other.seedColor;
  }

  @override
  int get hashCode => Object.hash(id, name, seedColor);

  @override
  String toString() => 'ColorPalette(id: $id, name: $name)';
}

/// The 20 built-in popular color palettes offered by Custom color.
abstract final class ColorPalettes {
  /// Palette selected on a fresh install. Matches the NEXOR brand seed.
  static const String defaultPaletteId = 'purple';

  static const List<ColorPalette> builtIn = <ColorPalette>[
    ColorPalette(id: 'purple', name: 'Purple', seedColor: 0xFF6750A4),
    ColorPalette(id: 'blue', name: 'Blue', seedColor: 0xFF0061A4),
    ColorPalette(id: 'green', name: 'Green', seedColor: 0xFF2E7D32),
    ColorPalette(id: 'coral', name: 'Coral', seedColor: 0xFFC94A6A),
    ColorPalette(id: 'amber', name: 'Amber', seedColor: 0xFF9A6B00),
    ColorPalette(id: 'teal', name: 'Teal', seedColor: 0xFF006A6A),
    ColorPalette(id: 'mono', name: 'Mono', seedColor: 0xFF46464F),
    ColorPalette(id: 'indigo', name: 'Indigo', seedColor: 0xFF3949AB),
    ColorPalette(id: 'cyan', name: 'Cyan', seedColor: 0xFF007C91),
    ColorPalette(id: 'lime', name: 'Lime', seedColor: 0xFF558B2F),
    ColorPalette(id: 'orange', name: 'Orange', seedColor: 0xFFA64B00),
    ColorPalette(id: 'pink', name: 'Pink', seedColor: 0xFFC2185B),
    ColorPalette(id: 'red', name: 'Red', seedColor: 0xFFB3261E),
    ColorPalette(id: 'brown', name: 'Brown', seedColor: 0xFF6D4C41),
    ColorPalette(id: 'slate', name: 'Slate', seedColor: 0xFF546E7A),
    ColorPalette(id: 'sky', name: 'Sky', seedColor: 0xFF0288D1),
    ColorPalette(id: 'mint', name: 'Mint', seedColor: 0xFF00897B),
    ColorPalette(id: 'peach', name: 'Peach', seedColor: 0xFFC26A3D),
    ColorPalette(id: 'berry', name: 'Berry', seedColor: 0xFF8E2F6F),
    ColorPalette(id: 'sand', name: 'Sand', seedColor: 0xFF8C6D46),
  ];

  static bool isKnown(String id) {
    for (final palette in builtIn) {
      if (palette.id == id) {
        return true;
      }
    }
    return false;
  }

  /// Returns the palette with [id], or the default palette for unknown IDs.
  static ColorPalette byId(String id) {
    for (final palette in builtIn) {
      if (palette.id == id) {
        return palette;
      }
    }
    return builtIn.first;
  }
}
