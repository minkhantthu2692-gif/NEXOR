import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/features/translator/domain/translation_prompt_style.dart';
import 'package:universal_document_studio/features/translator/domain/translator_language.dart';

void main() {
  group('TranslatorLanguages', () {
    test('provides auto detect and common languages with stable defaults', () {
      expect(TranslatorLanguage.autoDetect.code, 'auto');
      expect(TranslatorLanguage.autoDetect.isAutoDetect, isTrue);
      expect(TranslatorLanguages.defaultSourceCode, 'auto');
      expect(TranslatorLanguages.defaultTargetCode, 'en');
      expect(TranslatorLanguages.byCode('auto'), TranslatorLanguage.autoDetect);
      expect(TranslatorLanguages.byCode('en')?.name, 'English');
      expect(TranslatorLanguages.byCode('my')?.name, 'Burmese');
      expect(TranslatorLanguages.byCode('unknown'), isNull);
      expect(TranslatorLanguages.isKnownCode('auto'), isTrue);
      expect(TranslatorLanguages.isKnownCode('en'), isTrue);
      expect(TranslatorLanguages.isKnownCode('unknown'), isFalse);
      expect(TranslatorLanguages.isSelectableLanguageCode('auto'), isFalse);
      expect(TranslatorLanguages.nameFor('my'), 'Burmese');
      expect(TranslatorLanguages.nameFor('unknown'), 'unknown');
    });

    test('searches by name, native name, and code case-insensitively', () {
      expect(
        TranslatorLanguages.search('burm').map((language) => language.code),
        <String>['my'],
      );
      expect(
        TranslatorLanguages.search('日本語').map((language) => language.code),
        <String>['ja'],
      );
      expect(
        TranslatorLanguages.search('ZH-HANS').map((language) => language.code),
        <String>['zh-Hans'],
      );
      expect(
        TranslatorLanguages.search('auto').map((language) => language.code),
        isEmpty,
      );
      expect(
        TranslatorLanguages.search('auto', includeAutoDetect: true)
            .map((language) => language.code),
        <String>['auto'],
      );
      expect(
        TranslatorLanguages.search('').length,
        TranslatorLanguages.all.length,
      );
    });
  });

  group('TranslationPromptStyle', () {
    test('built-in styles cover every category and include the default', () {
      expect(
        TranslationPromptStyle.byId(TranslationPromptStyle.defaultStyleId),
        isNotNull,
      );
      for (final category in TranslationPromptCategory.values) {
        expect(
          TranslationPromptStyle.builtIn
              .where((style) => style.category == category),
          isNotEmpty,
          reason: '${category.label} needs at least one built-in style.',
        );
      }
      expect(TranslationPromptStyle.byId('missing'), isNull);
    });
  });
}
