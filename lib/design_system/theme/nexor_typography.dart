import 'package:flutter/material.dart';

/// Material 3 typography baseline for NEXOR.
abstract final class NexorTypography {
  static Typography material2021(ColorScheme colorScheme) {
    return Typography.material2021(
      platform: TargetPlatform.android,
      colorScheme: colorScheme,
    );
  }

  static TextTheme resolveTextTheme(
    Typography typography,
    Brightness brightness,
  ) {
    return brightness == Brightness.dark ? typography.white : typography.black;
  }
}
