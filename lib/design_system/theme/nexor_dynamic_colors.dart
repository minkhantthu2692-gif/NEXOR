import 'package:flutter/material.dart';

import '../../core/theme/dynamic_color.dart';
import '../tokens/nexor_colors.dart';

/// Builds complete Material 3 light and dark [ColorScheme]s from Android's
/// wallpaper-derived tonal palettes.
///
/// Legacy and fixed roles use the standard Material tone pairings. Newer
/// surface-container tones that fall between Android's 13 published stops are
/// interpolated between the neighboring neutral tones.
abstract final class NexorDynamicColors {
  static final ColorScheme _lightErrorRoles = NexorColors.lightScheme();
  static final ColorScheme _darkErrorRoles = NexorColors.darkScheme();

  static ColorScheme light(DynamicColorPalettes palettes) {
    final primary = _TonalPalette(palettes.primary);
    final secondary = _TonalPalette(palettes.secondary);
    final tertiary = _TonalPalette(palettes.tertiary);
    final neutral = _TonalPalette(palettes.neutral);
    final neutralVariant = _TonalPalette(palettes.neutralVariant);

    return ColorScheme(
      brightness: Brightness.light,
      primary: primary.tone(40),
      onPrimary: primary.tone(100),
      primaryContainer: primary.tone(90),
      onPrimaryContainer: primary.tone(10),
      primaryFixed: primary.tone(90),
      primaryFixedDim: primary.tone(80),
      onPrimaryFixed: primary.tone(10),
      onPrimaryFixedVariant: primary.tone(30),
      secondary: secondary.tone(40),
      onSecondary: secondary.tone(100),
      secondaryContainer: secondary.tone(90),
      onSecondaryContainer: secondary.tone(10),
      secondaryFixed: secondary.tone(90),
      secondaryFixedDim: secondary.tone(80),
      onSecondaryFixed: secondary.tone(10),
      onSecondaryFixedVariant: secondary.tone(30),
      tertiary: tertiary.tone(40),
      onTertiary: tertiary.tone(100),
      tertiaryContainer: tertiary.tone(90),
      onTertiaryContainer: tertiary.tone(10),
      tertiaryFixed: tertiary.tone(90),
      tertiaryFixedDim: tertiary.tone(80),
      onTertiaryFixed: tertiary.tone(10),
      onTertiaryFixedVariant: tertiary.tone(30),
      error: _lightErrorRoles.error,
      onError: _lightErrorRoles.onError,
      errorContainer: _lightErrorRoles.errorContainer,
      onErrorContainer: _lightErrorRoles.onErrorContainer,
      surface: neutral.tone(98),
      onSurface: neutral.tone(10),
      surfaceDim: neutral.tone(87),
      surfaceBright: neutral.tone(98),
      surfaceContainerLowest: neutral.tone(100),
      surfaceContainerLow: neutral.tone(96),
      surfaceContainer: neutral.tone(94),
      surfaceContainerHigh: neutral.tone(92),
      surfaceContainerHighest: neutral.tone(90),
      onSurfaceVariant: neutralVariant.tone(30),
      outline: neutralVariant.tone(50),
      outlineVariant: neutralVariant.tone(80),
      shadow: neutral.tone(0),
      scrim: neutral.tone(0),
      inverseSurface: neutral.tone(20),
      onInverseSurface: neutral.tone(95),
      inversePrimary: primary.tone(80),
      surfaceTint: primary.tone(40),
    );
  }

  static ColorScheme dark(DynamicColorPalettes palettes) {
    final primary = _TonalPalette(palettes.primary);
    final secondary = _TonalPalette(palettes.secondary);
    final tertiary = _TonalPalette(palettes.tertiary);
    final neutral = _TonalPalette(palettes.neutral);
    final neutralVariant = _TonalPalette(palettes.neutralVariant);

    return ColorScheme(
      brightness: Brightness.dark,
      primary: primary.tone(80),
      onPrimary: primary.tone(20),
      primaryContainer: primary.tone(30),
      onPrimaryContainer: primary.tone(90),
      primaryFixed: primary.tone(90),
      primaryFixedDim: primary.tone(80),
      onPrimaryFixed: primary.tone(10),
      onPrimaryFixedVariant: primary.tone(30),
      secondary: secondary.tone(80),
      onSecondary: secondary.tone(20),
      secondaryContainer: secondary.tone(30),
      onSecondaryContainer: secondary.tone(90),
      secondaryFixed: secondary.tone(90),
      secondaryFixedDim: secondary.tone(80),
      onSecondaryFixed: secondary.tone(10),
      onSecondaryFixedVariant: secondary.tone(30),
      tertiary: tertiary.tone(80),
      onTertiary: tertiary.tone(20),
      tertiaryContainer: tertiary.tone(30),
      onTertiaryContainer: tertiary.tone(90),
      tertiaryFixed: tertiary.tone(90),
      tertiaryFixedDim: tertiary.tone(80),
      onTertiaryFixed: tertiary.tone(10),
      onTertiaryFixedVariant: tertiary.tone(30),
      error: _darkErrorRoles.error,
      onError: _darkErrorRoles.onError,
      errorContainer: _darkErrorRoles.errorContainer,
      onErrorContainer: _darkErrorRoles.onErrorContainer,
      surface: neutral.tone(6),
      onSurface: neutral.tone(90),
      surfaceDim: neutral.tone(6),
      surfaceBright: neutral.tone(24),
      surfaceContainerLowest: neutral.tone(4),
      surfaceContainerLow: neutral.tone(10),
      surfaceContainer: neutral.tone(12),
      surfaceContainerHigh: neutral.tone(17),
      surfaceContainerHighest: neutral.tone(22),
      onSurfaceVariant: neutralVariant.tone(80),
      outline: neutralVariant.tone(60),
      outlineVariant: neutralVariant.tone(30),
      shadow: neutral.tone(0),
      scrim: neutral.tone(0),
      inverseSurface: neutral.tone(90),
      onInverseSurface: neutral.tone(20),
      inversePrimary: primary.tone(40),
      surfaceTint: primary.tone(80),
    );
  }
}

final class _TonalPalette {
  const _TonalPalette(this._colors);

  final List<int> _colors;

  Color tone(double tone) {
    const tones = DynamicColorPalettes.tones;
    if (tone <= tones.first) {
      return Color(_colors.first);
    }
    if (tone >= tones.last) {
      return Color(_colors.last);
    }
    for (var index = 0; index < tones.length - 1; index++) {
      final lower = tones[index];
      final upper = tones[index + 1];
      if (tone == lower) {
        return Color(_colors[index]);
      }
      if (tone == upper) {
        return Color(_colors[index + 1]);
      }
      if (tone > lower && tone < upper) {
        final fraction = (tone - lower) / (upper - lower);
        return Color.lerp(
          Color(_colors[index]),
          Color(_colors[index + 1]),
          fraction,
        )!;
      }
    }
    return Color(_colors.last);
  }
}
