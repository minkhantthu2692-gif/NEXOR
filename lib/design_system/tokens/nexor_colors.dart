import 'package:flutter/material.dart';

/// Core brand and color-role entry points for NEXOR.
///
/// All UI colors must come from the generated [ColorScheme] tonal roles rather
/// than arbitrary hardcoded values.
abstract final class NexorColors {
  /// Seed color used to derive the Material 3 tonal palettes.
  static const Color seed = Color(0xFF6750A4);

  static ColorScheme lightScheme() {
    return ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.light,
    );
  }

  static ColorScheme darkScheme() {
    return ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
    );
  }
}
