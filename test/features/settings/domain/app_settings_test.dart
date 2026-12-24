import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/features/settings/domain/app_settings.dart';

void main() {
  group('AppSettings', () {
    test('defaults target system theme with safe initial toggles', () {
      const settings = AppSettings.defaults();

      expect(settings.themeMode, AppThemeMode.system);
      expect(settings.dynamicColorEnabled, isFalse);
      expect(settings.hapticsEnabled, isTrue);
      expect(settings.animationsEnabled, isTrue);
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
      expect(updated.animationsEnabled, original.animationsEnabled);
    });

    test('uses value equality and consistent hash codes', () {
      const a = AppSettings.defaults();
      const b = AppSettings(
        themeMode: AppThemeMode.system,
        dynamicColorEnabled: false,
        hapticsEnabled: true,
        animationsEnabled: true,
      );
      final c = a.copyWith(themeMode: AppThemeMode.light);

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
      expect({a, c}, hasLength(2));
    });
  });
}
