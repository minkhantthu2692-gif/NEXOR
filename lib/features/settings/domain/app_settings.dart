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
    required this.hapticsEnabled,
    required this.animationsEnabled,
  });

  /// Initial defaults for a fresh install.
  ///
  /// Dynamic color defaults off until platform wallpaper-color support is
  /// implemented.
  const AppSettings.defaults()
      : themeMode = AppThemeMode.system,
        dynamicColorEnabled = false,
        hapticsEnabled = true,
        animationsEnabled = true;

  final AppThemeMode themeMode;
  final bool dynamicColorEnabled;
  final bool hapticsEnabled;
  final bool animationsEnabled;

  AppSettings copyWith({
    AppThemeMode? themeMode,
    bool? dynamicColorEnabled,
    bool? hapticsEnabled,
    bool? animationsEnabled,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      dynamicColorEnabled: dynamicColorEnabled ?? this.dynamicColorEnabled,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      animationsEnabled: animationsEnabled ?? this.animationsEnabled,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AppSettings &&
            runtimeType == other.runtimeType &&
            themeMode == other.themeMode &&
            dynamicColorEnabled == other.dynamicColorEnabled &&
            hapticsEnabled == other.hapticsEnabled &&
            animationsEnabled == other.animationsEnabled;
  }

  @override
  int get hashCode => Object.hash(
        themeMode,
        dynamicColorEnabled,
        hapticsEnabled,
        animationsEnabled,
      );

  @override
  String toString() {
    return 'AppSettings(themeMode: $themeMode, '
        'dynamicColorEnabled: $dynamicColorEnabled, '
        'hapticsEnabled: $hapticsEnabled, '
        'animationsEnabled: $animationsEnabled)';
  }
}
