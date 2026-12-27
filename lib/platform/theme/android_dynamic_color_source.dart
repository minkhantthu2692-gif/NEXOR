import 'package:flutter/services.dart';

import '../../core/theme/dynamic_color.dart';

/// Reads Android 12+ wallpaper tonal palettes through [DynamicColorBridge].
///
/// Unsupported devices, missing platform implementations, and malformed
/// payloads resolve to `null` so the app can fall back to the brand seed.
final class AndroidDynamicColorSource implements DynamicColorSource {
  AndroidDynamicColorSource({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel(channelName);

  /// Method channel shared with `DynamicColorBridge.kt`.
  static const String channelName =
      'com.nexor.universal_document_studio/dynamic_color';

  /// Platform method returning the palette map or `null` when unsupported.
  static const String readPalettesMethod = 'readPalettes';

  final MethodChannel _channel;

  @override
  Future<DynamicColorPalettes?> readPalettes() async {
    try {
      final result = await _channel.invokeMethod<Object?>(readPalettesMethod);
      if (result == null) {
        return null;
      }
      if (result is! Map) {
        throw const FormatException('Dynamic color payload must be a map.');
      }
      return DynamicColorPalettes(
        primary: _readPalette(result, 'primary'),
        secondary: _readPalette(result, 'secondary'),
        tertiary: _readPalette(result, 'tertiary'),
        neutral: _readPalette(result, 'neutral'),
        neutralVariant: _readPalette(result, 'neutralVariant'),
      );
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    } on FormatException {
      return null;
    } on ArgumentError {
      return null;
    }
  }

  List<int> _readPalette(Map<Object?, Object?> payload, String name) {
    final raw = payload[name];
    if (raw is! List) {
      throw FormatException('Dynamic color palette "$name" is missing.');
    }
    final colors = <int>[];
    for (final value in raw) {
      if (value is! int) {
        throw FormatException('Dynamic color palette "$name" is malformed.');
      }
      if (value < -0x80000000 || value > 0xFFFFFFFF) {
        throw FormatException('Dynamic color palette "$name" is malformed.');
      }
      // Android sends ARGB ints as signed 32-bit values over the method
      // channel, so normalize negative values to unsigned 0xAARRGGBB.
      colors.add(value & 0xFFFFFFFF);
    }
    return colors;
  }
}
