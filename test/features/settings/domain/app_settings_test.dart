import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/core/theme/color_palettes.dart';
import 'package:universal_document_studio/features/settings/domain/app_settings.dart';

void main() {
  group('AppSettings', () {
    test('defaults target system theme with safe initial toggles', () {
      const settings = AppSettings.defaults();

      expect(settings.themeMode, AppThemeMode.system);
      expect(settings.dynamicColorEnabled, isFalse);
      expect(settings.customColorEnabled, isFalse);
      expect(settings.customColorPaletteId, ColorPalettes.defaultPaletteId);
      expect(settings.hapticsEnabled, isTrue);
      expect(settings.animationsEnabled, isTrue);
      expect(settings.translatorInputLimit, 6000);
    });

    test('copyWith replaces only the provided fields', () {
      const original = AppSettings.defaults();

      final updated = original.copyWith(
        themeMode: AppThemeMode.dark,
        hapticsEnabled: false,
      );

      expect(updated.themeMode, AppThemeMode.dark);
      expect(updated.hapticsEnabled, isFalse);
      expect(updated.dynamicColorEnabled, original.dynamicColorEnabled);
      expect(updated.customColorEnabled, original.customColorEnabled);
      expect(updated.customColorPaletteId, original.customColorPaletteId);
      expect(updated.animationsEnabled, original.animationsEnabled);
      expect(updated.translatorInputLimit, original.translatorInputLimit);

      final limited = original.copyWith(translatorInputLimit: 2500);
      expect(limited.translatorInputLimit, 2500);
    });

    test('copyWith changes custom color state and palette independently', () {
      const original = AppSettings.defaults();

      final selected = original.copyWith(customColorPaletteId: 'teal');
      final enabled = selected.copyWith(customColorEnabled: true);
      final disabled = enabled.copyWith(customColorEnabled: false);

      expect(selected.customColorEnabled, isFalse);
      expect(selected.customColorPaletteId, 'teal');
      expect(enabled.customColorEnabled, isTrue);
      expect(enabled.customColorPaletteId, 'teal');
      expect(disabled.customColorEnabled, isFalse);
      expect(disabled.customColorPaletteId, 'teal');
    });

    test('uses value equality and consistent hash codes', () {
      const a = AppSettings.defaults();
      const b = AppSettings(
        themeMode: AppThemeMode.system,
        dynamicColorEnabled: false,
        customColorEnabled: false,
        customColorPaletteId: ColorPalettes.defaultPaletteId,
        hapticsEnabled: true,
        animationsEnabled: true,
      );
      final c = a.copyWith(themeMode: AppThemeMode.light);
      final d = a.copyWith(customColorPaletteId: 'teal');

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
      expect(a, isNot(equals(d)));
      expect({a, c, d}, hasLength(3));
    });
  });
}
