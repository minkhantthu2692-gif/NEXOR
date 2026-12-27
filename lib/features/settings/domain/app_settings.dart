import '../../../core/theme/color_palettes.dart';

/// User-selectable appearance mode.
enum AppThemeMode { system, light, dark }

/// Typed, locally persisted app-level settings.
///
/// This is a pure domain value object: it carries no Flutter, Android, or
/// serialization concerns. New fields should be added with sensible defaults
/// so existing stored payloads continue to load.
final class AppSettings {
  const AppSettings({
    required this.themeMode,
    required this.dynamicColorEnabled,
    required this.customColorEnabled,
    required this.customColorPaletteId,
    required this.hapticsEnabled,
    required this.animationsEnabled,
    this.translatorInputLimit = defaultTranslatorInputLimit,
  });

  static const int defaultTranslatorInputLimit = 6000;
  static const int minTranslatorInputLimit = 100;
  static const int maxTranslatorInputLimit = 50000;

  /// Initial defaults for a fresh install.
  ///
  /// Dynamic and custom color default off until the user opts in. The selected
  /// custom palette is stored independently from the on/off state so it is
  /// preserved while Custom color is disabled.
  const AppSettings.defaults()
      : themeMode = AppThemeMode.system,
        dynamicColorEnabled = false,
        customColorEnabled = false,
        customColorPaletteId = ColorPalettes.defaultPaletteId,
        hapticsEnabled = true,
        animationsEnabled = true,
        translatorInputLimit = defaultTranslatorInputLimit;

  final AppThemeMode themeMode;
  final bool dynamicColorEnabled;
  final bool customColorEnabled;
  final String customColorPaletteId;
  final bool hapticsEnabled;
  final bool animationsEnabled;

  /// Maximum number of Unicode characters sent in one translation request.
  final int translatorInputLimit;

  AppSettings copyWith({
    AppThemeMode? themeMode,
    bool? dynamicColorEnabled,
    bool? customColorEnabled,
    String? customColorPaletteId,
    bool? hapticsEnabled,
    bool? animationsEnabled,
    int? translatorInputLimit,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      dynamicColorEnabled: dynamicColorEnabled ?? this.dynamicColorEnabled,
      customColorEnabled: customColorEnabled ?? this.customColorEnabled,
      customColorPaletteId: customColorPaletteId ?? this.customColorPaletteId,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      animationsEnabled: animationsEnabled ?? this.animationsEnabled,
      translatorInputLimit: translatorInputLimit ?? this.translatorInputLimit,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AppSettings &&
            runtimeType == other.runtimeType &&
            themeMode == other.themeMode &&
            dynamicColorEnabled == other.dynamicColorEnabled &&
            customColorEnabled == other.customColorEnabled &&
            customColorPaletteId == other.customColorPaletteId &&
            hapticsEnabled == other.hapticsEnabled &&
            animationsEnabled == other.animationsEnabled &&
            translatorInputLimit == other.translatorInputLimit;
  }

  @override
  int get hashCode => Object.hash(
        themeMode,
        dynamicColorEnabled,
        customColorEnabled,
        customColorPaletteId,
        hapticsEnabled,
        animationsEnabled,
        translatorInputLimit,
      );

  @override
  String toString() {
    return 'AppSettings(themeMode: $themeMode, '
        'dynamicColorEnabled: $dynamicColorEnabled, '
        'customColorEnabled: $customColorEnabled, '
        'customColorPaletteId: $customColorPaletteId, '
        'hapticsEnabled: $hapticsEnabled, '
        'animationsEnabled: $animationsEnabled, '
        'translatorInputLimit: $translatorInputLimit)';
  }
}
