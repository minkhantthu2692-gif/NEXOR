import '../../../core/theme/color_palettes.dart';
import '../domain/app_settings.dart';
import '../domain/settings_exceptions.dart';
import '../domain/settings_repository.dart';

typedef SettingsListener = void Function();

/// Lifecycle of the initial settings load.
enum SettingsStatus { loading, ready, error }

/// Owns app-level settings state, saves changes, and notifies listeners.
///
/// This is pure Dart (no Flutter, widget, or platform imports) so it can be
/// unit tested directly. UI layers subscribe with [addListener] and read
/// [settings], [status], [loadError], [saveError], and [isSaving].
final class SettingsController {
  SettingsController(this._repository);

  final SettingsRepository _repository;
  final List<SettingsListener> _listeners = <SettingsListener>[];

  AppSettings _settings = const AppSettings.defaults();
  SettingsStatus _status = SettingsStatus.loading;
  SettingsException? _loadError;
  SettingsException? _saveError;
  bool _isSaving = false;
  bool _isDisposed = false;

  AppSettings get settings => _settings;
  SettingsStatus get status => _status;
  SettingsException? get loadError => _loadError;
  SettingsException? get saveError => _saveError;
  bool get isSaving => _isSaving;

  void addListener(SettingsListener listener) {
    if (_isDisposed) {
      return;
    }
    _listeners.add(listener);
  }

  void removeListener(SettingsListener listener) {
    _listeners.remove(listener);
  }

  void dispose() {
    _isDisposed = true;
    _listeners.clear();
  }

  /// Loads persisted settings, replacing the current state on success.
  ///
  /// Typed failures from the repository are kept in [loadError] and leave
  /// [status] as [SettingsStatus.error]; unexpected failures are wrapped as
  /// [SettingsOperationException].
  Future<void> load() async {
    if (_isDisposed) {
      return;
    }
    _status = SettingsStatus.loading;
    _loadError = null;
    _saveError = null;
    _notify();

    try {
      final loaded = await _repository.load();
      if (_isDisposed) {
        return;
      }
      _settings = loaded;
      _status = SettingsStatus.ready;
    } on SettingsException catch (error) {
      if (_isDisposed) {
        return;
      }
      _loadError = error;
      _status = SettingsStatus.error;
    } on Object {
      if (_isDisposed) {
        return;
      }
      _loadError = const SettingsOperationException(
        'Settings could not be loaded from local storage.',
      );
      _status = SettingsStatus.error;
    }
    _notify();
  }

  Future<bool> setThemeMode(AppThemeMode themeMode) {
    return _save(_settings.copyWith(themeMode: themeMode));
  }

  Future<bool> setDynamicColorEnabled(bool enabled) {
    return _save(_settings.copyWith(dynamicColorEnabled: enabled));
  }

  /// Enables or disables Custom color without changing the selected palette.
  Future<bool> setCustomColorEnabled(bool enabled) {
    return _save(_settings.copyWith(customColorEnabled: enabled));
  }

  /// Selects a built-in palette by ID, independent of enabled state.
  Future<bool> setCustomColorPaletteId(String paletteId) {
    if (!ColorPalettes.isKnown(paletteId)) {
      return Future<bool>.value(false);
    }
    return _save(_settings.copyWith(customColorPaletteId: paletteId));
  }

  Future<bool> setHapticsEnabled(bool enabled) {
    return _save(_settings.copyWith(hapticsEnabled: enabled));
  }

  Future<bool> setAnimationsEnabled(bool enabled) {
    return _save(_settings.copyWith(animationsEnabled: enabled));
  }

  /// Sets the maximum characters sent in one translation request.
  Future<bool> setTranslatorInputLimit(int limit) {
    if (limit < AppSettings.minTranslatorInputLimit ||
        limit > AppSettings.maxTranslatorInputLimit) {
      return Future<bool>.value(false);
    }
    return _save(_settings.copyWith(translatorInputLimit: limit));
  }

  /// Saves [AppSettings.defaults] and returns to the ready state.
  ///
  /// Used as the explicit recovery action after a load error.
  Future<bool> resetToDefaults() async {
    if (_isDisposed || _isSaving) {
      return false;
    }
    _isSaving = true;
    _saveError = null;
    _notify();

    var succeeded = false;
    try {
      const defaults = AppSettings.defaults();
      await _repository.save(defaults);
      if (!_isDisposed) {
        _settings = defaults;
        _loadError = null;
        _status = SettingsStatus.ready;
        succeeded = true;
      }
    } on SettingsException catch (error) {
      if (!_isDisposed) {
        _saveError = error;
      }
    } on Object {
      if (!_isDisposed) {
        _saveError = const SettingsOperationException(
          'Settings could not be saved to local storage.',
        );
      }
    } finally {
      if (!_isDisposed) {
        _isSaving = false;
        _notify();
      }
    }
    return succeeded;
  }

  Future<bool> _save(AppSettings next) async {
    if (_isDisposed || _isSaving || _status != SettingsStatus.ready) {
      return false;
    }
    final previous = _settings;
    _isSaving = true;
    _settings = next;
    _saveError = null;
    _notify();

    var succeeded = false;
    try {
      await _repository.save(next);
      succeeded = !_isDisposed;
    } on SettingsException catch (error) {
      if (!_isDisposed) {
        _settings = previous;
        _saveError = error;
      }
    } on Object {
      if (!_isDisposed) {
        _settings = previous;
        _saveError = const SettingsOperationException(
          'Settings could not be saved to local storage.',
        );
      }
    } finally {
      if (!_isDisposed) {
        _isSaving = false;
        _notify();
      }
    }
    return succeeded;
  }

  void _notify() {
    if (_isDisposed) {
      return;
    }
    for (final listener in List<SettingsListener>.of(_listeners)) {
      listener();
    }
  }
}
