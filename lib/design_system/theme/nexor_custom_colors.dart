import 'package:flutter/material.dart';

import '../../core/theme/color_palettes.dart';

/// Builds complete Material 3 light and dark [ColorScheme]s from a built-in
/// custom palette's seed color.
abstract final class NexorCustomColors {
  static ColorScheme light(ColorPalette palette) {
    return ColorScheme.fromSeed(
      seedColor: Color(palette.seedColor),
      brightness: Brightness.light,
    );
  }

  static ColorScheme dark(ColorPalette palette) {
    return ColorScheme.fromSeed(
      seedColor: Color(palette.seedColor),
      brightness: Brightness.dark,
    );
  }
}
