import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../design_system/design_system.dart';
import '../features/documents/application/document_library_controller.dart';
import '../features/documents/domain/document_highlight_repository.dart';
import '../features/documents/domain/document_note_repository.dart';
import '../features/documents/domain/document_repository.dart';
import '../features/settings/application/settings_controller.dart';
import '../features/settings/domain/app_settings.dart';
import '../features/settings/domain/settings_repository.dart';
import 'routing/app_router.dart';

class NexorApp extends StatefulWidget {
  const NexorApp({
    super.key,
    required this.settingsRepository,
    required this.documentRepository,
    required this.documentNoteRepository,
    required this.documentHighlightRepository,
    this.initialLocation,
  });

  final SettingsRepository settingsRepository;
  final DocumentRepository documentRepository;
  final DocumentNoteRepository documentNoteRepository;
  final DocumentHighlightRepository documentHighlightRepository;
  final String? initialLocation;

  @override
  State<NexorApp> createState() => _NexorAppState();
}

class _NexorAppState extends State<NexorApp> {
  late final SettingsController _settingsController;
  late final DocumentLibraryController _documentLibraryController;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _settingsController = SettingsController(widget.settingsRepository)
      ..addListener(_onSettingsChanged);
    _documentLibraryController = DocumentLibraryController(
      widget.documentRepository,
    );
    _router = createNexorRouter(
      settingsController: _settingsController,
      documentLibraryController: _documentLibraryController,
      documentNoteRepository: widget.documentNoteRepository,
      documentHighlightRepository: widget.documentHighlightRepository,
      initialLocation: widget.initialLocation,
    );
    unawaited(_settingsController.load());
    unawaited(_documentLibraryController.load());
  }

  void _onSettingsChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _router.dispose();
    _settingsController
      ..removeListener(_onSettingsChanged)
      ..dispose();
    _documentLibraryController.dispose();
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
    return MaterialApp.router(
      title: 'NEXOR',
      debugShowCheckedModeBanner: false,
      theme: NexorTheme.light(),
      darkTheme: NexorTheme.dark(),
      themeMode: _themeModeFor(_settingsController.settings.themeMode),
      routerConfig: _router,
    );
  }
}
