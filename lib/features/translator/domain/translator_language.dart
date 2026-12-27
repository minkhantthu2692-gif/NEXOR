import 'translator_exceptions.dart';

/// One selectable translation language.
final class TranslatorLanguage {
  factory TranslatorLanguage({
    required String code,
    required String name,
    String nativeName = '',
  }) {
    final trimmedCode = code.trim();
    final trimmedName = name.trim();
    final trimmedNative = nativeName.trim();
    if (trimmedCode.isEmpty) {
      throw const InvalidTranslationDataException(
        'Language code must not be blank.',
      );
    }
    if (trimmedName.isEmpty) {
      throw const InvalidTranslationDataException(
        'Language name must not be blank.',
      );
    }
    return TranslatorLanguage._(
      code: trimmedCode,
      name: trimmedName,
      nativeName: trimmedNative,
    );
  }

  const TranslatorLanguage._({
    required this.code,
    required this.name,
    required this.nativeName,
  });

  /// Special source option that asks the engine to detect the language.
  static const String autoDetectCode = 'auto';

  /// Special source option that asks the engine to detect the language.
  static const TranslatorLanguage autoDetect = TranslatorLanguage._(
    code: autoDetectCode,
    name: 'Auto detect',
    nativeName: '',
  );

  final String code;
  final String name;
  final String nativeName;

  bool get isAutoDetect => code == autoDetectCode;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is TranslatorLanguage &&
            runtimeType == other.runtimeType &&
            code == other.code &&
            name == other.name &&
            nativeName == other.nativeName;
  }

  @override
  int get hashCode => Object.hash(code, name, nativeName);

  @override
  String toString() {
    return 'TranslatorLanguage(code: $code, name: $name, '
        'nativeName: $nativeName)';
  }
}

/// Built-in, dependency-free translation language catalog.
abstract final class TranslatorLanguages {
  static const String defaultSourceCode = TranslatorLanguage.autoDetectCode;
  static const String defaultTargetCode = 'en';

  /// Languages selectable as a source or target language.
  static const List<TranslatorLanguage> all = <TranslatorLanguage>[
    TranslatorLanguage._(code: 'en', name: 'English', nativeName: 'English'),
    TranslatorLanguage._(code: 'my', name: 'Burmese', nativeName: 'မြန်မာ'),
    TranslatorLanguage._(
      code: 'zh-Hans',
      name: 'Chinese (Simplified)',
      nativeName: '简体中文',
    ),
    TranslatorLanguage._(
      code: 'zh-Hant',
      name: 'Chinese (Traditional)',
      nativeName: '繁體中文',
    ),
    TranslatorLanguage._(code: 'ja', name: 'Japanese', nativeName: '日本語'),
    TranslatorLanguage._(code: 'ko', name: 'Korean', nativeName: '한국어'),
    TranslatorLanguage._(code: 'hi', name: 'Hindi', nativeName: 'हिन्दी'),
    TranslatorLanguage._(code: 'th', name: 'Thai', nativeName: 'ไทย'),
    TranslatorLanguage._(
      code: 'vi',
      name: 'Vietnamese',
      nativeName: 'Tiếng Việt',
    ),
    TranslatorLanguage._(
      code: 'id',
      name: 'Indonesian',
      nativeName: 'Bahasa Indonesia',
    ),
    TranslatorLanguage._(
      code: 'ms',
      name: 'Malay',
      nativeName: 'Bahasa Melayu',
    ),
    TranslatorLanguage._(code: 'fil', name: 'Filipino', nativeName: 'Filipino'),
    TranslatorLanguage._(code: 'ta', name: 'Tamil', nativeName: 'தமிழ்'),
    TranslatorLanguage._(code: 'te', name: 'Telugu', nativeName: 'తెలుగు'),
    TranslatorLanguage._(code: 'ur', name: 'Urdu', nativeName: 'اردو'),
    TranslatorLanguage._(code: 'bn', name: 'Bengali', nativeName: 'বাংলা'),
    TranslatorLanguage._(code: 'ar', name: 'Arabic', nativeName: 'العربية'),
    TranslatorLanguage._(code: 'fr', name: 'French', nativeName: 'Français'),
    TranslatorLanguage._(code: 'de', name: 'German', nativeName: 'Deutsch'),
    TranslatorLanguage._(code: 'es', name: 'Spanish', nativeName: 'Español'),
    TranslatorLanguage._(
      code: 'pt',
      name: 'Portuguese',
      nativeName: 'Português',
    ),
    TranslatorLanguage._(code: 'it', name: 'Italian', nativeName: 'Italiano'),
    TranslatorLanguage._(code: 'ru', name: 'Russian', nativeName: 'Русский'),
    TranslatorLanguage._(code: 'tr', name: 'Turkish', nativeName: 'Türkçe'),
    TranslatorLanguage._(code: 'nl', name: 'Dutch', nativeName: 'Nederlands'),
    TranslatorLanguage._(code: 'pl', name: 'Polish', nativeName: 'Polski'),
    TranslatorLanguage._(
      code: 'uk',
      name: 'Ukrainian',
      nativeName: 'Українська',
    ),
    TranslatorLanguage._(code: 'fa', name: 'Persian', nativeName: 'فارسی'),
    TranslatorLanguage._(code: 'sw', name: 'Swahili', nativeName: 'Kiswahili'),
    TranslatorLanguage._(code: 'he', name: 'Hebrew', nativeName: 'עברית'),
    TranslatorLanguage._(code: 'el', name: 'Greek', nativeName: 'Ελληνικά'),
    TranslatorLanguage._(code: 'cs', name: 'Czech', nativeName: 'Čeština'),
    TranslatorLanguage._(code: 'sv', name: 'Swedish', nativeName: 'Svenska'),
    TranslatorLanguage._(code: 'da', name: 'Danish', nativeName: 'Dansk'),
    TranslatorLanguage._(code: 'no', name: 'Norwegian', nativeName: 'Norsk'),
    TranslatorLanguage._(code: 'fi', name: 'Finnish', nativeName: 'Suomi'),
    TranslatorLanguage._(code: 'hu', name: 'Hungarian', nativeName: 'Magyar'),
    TranslatorLanguage._(code: 'ro', name: 'Romanian', nativeName: 'Română'),
    TranslatorLanguage._(
      code: 'bg',
      name: 'Bulgarian',
      nativeName: 'Български',
    ),
    TranslatorLanguage._(code: 'km', name: 'Khmer', nativeName: 'ខ្មែរ'),
    TranslatorLanguage._(code: 'lo', name: 'Lao', nativeName: 'ລາວ'),
    TranslatorLanguage._(code: 'ne', name: 'Nepali', nativeName: 'नेपाली'),
    TranslatorLanguage._(code: 'si', name: 'Sinhala', nativeName: 'සිංහල'),
    TranslatorLanguage._(code: 'mn', name: 'Mongolian', nativeName: 'Монгол'),
  ];

  static final Map<String, TranslatorLanguage> _byCode =
      <String, TranslatorLanguage>{
    for (final language in all) language.code: language,
  };

  /// Returns the language for [code], including [TranslatorLanguage.autoDetect].
  static TranslatorLanguage? byCode(String code) {
    if (code == TranslatorLanguage.autoDetectCode) {
      return TranslatorLanguage.autoDetect;
    }
    return _byCode[code];
  }

  /// Returns user-facing English name for [code], or [code] when unknown.
  static String nameFor(String code) {
    return byCode(code)?.name ?? code;
  }

  static bool isKnownCode(String code) {
    return code == TranslatorLanguage.autoDetectCode ||
        _byCode.containsKey(code);
  }

  static bool isSelectableLanguageCode(String code) {
    return _byCode.containsKey(code);
  }

  /// Case-insensitive search over name, native name, and code.
  static List<TranslatorLanguage> search(
    String query, {
    bool includeAutoDetect = false,
  }) {
    final normalized = query.trim().toLowerCase();
    final source = <TranslatorLanguage>[
      if (includeAutoDetect) TranslatorLanguage.autoDetect,
      ...all,
    ];
    if (normalized.isEmpty) {
      return List<TranslatorLanguage>.unmodifiable(source);
    }
    return List<TranslatorLanguage>.unmodifiable(
      source.where((language) {
        return language.name.toLowerCase().contains(normalized) ||
            language.nativeName.toLowerCase().contains(normalized) ||
            language.code.toLowerCase().contains(normalized);
      }),
    );
  }
}
