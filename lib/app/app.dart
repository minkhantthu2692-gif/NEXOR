import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/storage/secret_store.dart';
import '../core/theme/color_palettes.dart';
import '../core/theme/dynamic_color.dart';
import '../design_system/design_system.dart';
import '../features/ai/application/ai_configuration_controller.dart';
import '../features/ai/domain/ai_configuration_repository.dart';
import '../features/ai/domain/ai_provider_gateway.dart';
import '../features/documents/application/document_library_controller.dart';
import '../features/documents/domain/document_highlight_repository.dart';
import '../features/documents/domain/document_note_repository.dart';
import '../features/documents/domain/document_repository.dart';
import '../features/scanner/application/scanner_controller.dart';
import '../features/scanner/domain/scanner_contracts.dart';
import '../features/settings/application/settings_controller.dart';
import '../features/settings/domain/app_settings.dart';
import '../features/settings/domain/settings_repository.dart';
import '../features/translator/application/translator_controller.dart';
import '../features/translator/data/byok_translation_engine.dart';
import '../features/translator/domain/custom_translation_prompt_repository.dart';
import '../features/translator/domain/translation_engine.dart';
import '../features/translator/domain/translation_history_repository.dart';
import 'routing/app_router.dart';

class NexorApp extends StatefulWidget {
  const NexorApp({
    super.key,
    required this.settingsRepository,
    required this.aiConfigurationRepository,
    required this.secretStore,
    required this.aiProviderGateway,
    required this.documentRepository,
    required this.documentNoteRepository,
    required this.documentHighlightRepository,
    required this.translationHistoryRepository,
    required this.customTranslationPromptRepository,
    this.translationEngine,
    this.scannerGateway = const UnavailableScannerGateway(),
    this.dynamicColorSource = const UnsupportedDynamicColorSource(),
    this.initialLocation,
  });

  final SettingsRepository settingsRepository;
  final AiConfigurationRepository aiConfigurationRepository;
  final SecretStore secretStore;
  final AiProviderGateway aiProviderGateway;
  final DocumentRepository documentRepository;
  final DocumentNoteRepository documentNoteRepository;
  final DocumentHighlightRepository documentHighlightRepository;
  final TranslationHistoryRepository translationHistoryRepository;
  final CustomTranslationPromptRepository customTranslationPromptRepository;

  /// Optional override for the translation engine; when omitted the app uses
  /// the configured BYOK provider/model through [ByokTranslationEngine].
  final TranslationEngine? translationEngine;

  /// Optional override for the camera access boundary of the Scanner feature;
  /// when omitted the app uses [UnavailableScannerGateway].
  final ScannerGateway scannerGateway;
  final DynamicColorSource dynamicColorSource;
  final String? initialLocation;

  @override
  State<NexorApp> createState() => _NexorAppState();
}

class _NexorAppState extends State<NexorApp> with WidgetsBindingObserver {
  late final SettingsController _settingsController;
  late final AiConfigurationController _aiConfigurationController;
  late final DocumentLibraryController _documentLibraryController;
  late final TranslatorController _translatorController;
  late final ScannerController _scannerController;
  late final GoRouter _router;
  final ValueNotifier<bool> _dynamicColorAvailable = ValueNotifier<bool>(
    false,
  );
  DynamicColorPalettes? _dynamicPalettes;
  bool _isLoadingDynamicColors = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _settingsController = SettingsController(widget.settingsRepository)
      ..addListener(_onSettingsChanged);
    _aiConfigurationController = AiConfigurationController(
      repository: widget.aiConfigurationRepository,
      secretStore: widget.secretStore,
      providerGateway: widget.aiProviderGateway,
    );
    _documentLibraryController = DocumentLibraryController(
      widget.documentRepository,
    );
    _translatorController = TranslatorController(
      historyRepository: widget.translationHistoryRepository,
      promptRepository: widget.customTranslationPromptRepository,
      engine: widget.translationEngine ??
          ByokTranslationEngine(
            aiConfigurationController: _aiConfigurationController,
          ),
      inputLimitProvider: () =>
          _settingsController.settings.translatorInputLimit,
    );
    _scannerController = ScannerController(gateway: widget.scannerGateway);
    _router = createNexorRouter(
      settingsController: _settingsController,
      aiConfigurationController: _aiConfigurationController,
      documentLibraryController: _documentLibraryController,
      translatorController: _translatorController,
      scannerController: _scannerController,
      documentNoteRepository: widget.documentNoteRepository,
      documentHighlightRepository: widget.documentHighlightRepository,
      dynamicColorAvailable: _dynamicColorAvailable,
      initialLocation: widget.initialLocation,
    );
    unawaited(_settingsController.load());
    unawaited(_aiConfigurationController.load());
    unawaited(_documentLibraryController.load());
    unawaited(_translatorController.load());
    unawaited(_scannerController.checkAccess());
    unawaited(_refreshDynamicColors());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refreshDynamicColors());
    }
  }

  Future<void> _refreshDynamicColors() async {
    if (_isLoadingDynamicColors) {
      return;
    }
    _isLoadingDynamicColors = true;
    DynamicColorPalettes? palettes;
    try {
      palettes = await widget.dynamicColorSource.readPalettes();
    } on Object {
      palettes = null;
    } finally {
      _isLoadingDynamicColors = false;
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _dynamicPalettes = palettes;
    });
    _dynamicColorAvailable.value = palettes != null;
  }

  void _onSettingsChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dynamicColorAvailable.dispose();
    _router.dispose();
    _settingsController
      ..removeListener(_onSettingsChanged)
      ..dispose();
    _aiConfigurationController.dispose();
    _documentLibraryController.dispose();
    _translatorController.dispose();
    _scannerController.dispose();
    super.dispose();
  }

  ThemeMode _themeModeFor(AppThemeMode mode) {
    return switch (mode) {
      AppThemeMode.system => ThemeMode.system,
      AppThemeMode.light => ThemeMode.light,
      AppThemeMode.dark => ThemeMode.dark,
    };
  }

  @override
  Widget build(BuildContext context) {
    final settings = _settingsController.settings;
    final palettes = settings.dynamicColorEnabled ? _dynamicPalettes : null;
    final customPalette = settings.customColorEnabled
        ? ColorPalettes.byId(settings.customColorPaletteId)
        : null;
    final ColorScheme? lightScheme;
    final ColorScheme? darkScheme;
    if (palettes != null) {
      lightScheme = NexorDynamicColors.light(palettes);
      darkScheme = NexorDynamicColors.dark(palettes);
    } else if (customPalette != null) {
      lightScheme = NexorCustomColors.light(customPalette);
      darkScheme = NexorCustomColors.dark(customPalette);
    } else {
      lightScheme = null;
      darkScheme = null;
    }
    return MaterialApp.router(
      title: 'NEXOR',
      debugShowCheckedModeBanner: false,
      theme: NexorTheme.light(colorScheme: lightScheme),
      darkTheme: NexorTheme.dark(colorScheme: darkScheme),
      themeMode: _themeModeFor(settings.themeMode),
      routerConfig: _router,
    );
  }
}
