import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/design_system.dart';
import '../../features/documents/application/document_library_controller.dart';
import '../../features/documents/domain/document_highlight_repository.dart';
import '../../features/documents/domain/document_note_repository.dart';
import '../../features/documents/presentation/document_library_page.dart';
import '../../features/ai/application/ai_configuration_controller.dart';
import '../../features/documents/presentation/document_viewer_page.dart';
import '../../features/settings/application/settings_controller.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../features/translator/application/translator_controller.dart';
import '../../features/translator/presentation/translator_page.dart';
import '../shell/app_shell.dart';
import '../shell/placeholder_page.dart';
import 'app_routes.dart';

GoRouter createNexorRouter({
  required SettingsController settingsController,
  required AiConfigurationController aiConfigurationController,
  required DocumentLibraryController documentLibraryController,
  required TranslatorController translatorController,
  required DocumentNoteRepository documentNoteRepository,
  required DocumentHighlightRepository documentHighlightRepository,
  required ValueListenable<bool> dynamicColorAvailable,
  String? initialLocation,
}) {
  final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation,
    redirect: (context, state) => AppRoutes.normalize(state.uri),
    errorBuilder: _buildErrorPage,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(
            navigationShell: navigationShell,
            settingsController: settingsController,
            documentLibraryController: documentLibraryController,
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) {
                  return DocumentLibraryPage(
                    controller: documentLibraryController,
                    documentNoteRepository: documentNoteRepository,
                    documentHighlightRepository: documentHighlightRepository,
                    onOpenDocument: (document) {
                      context.push(AppRoutes.document(document.id));
                    },
                    onOpenTranslator: () {
                      context.push(AppRoutes.translator);
                    },
                  );
                },
                routes: [
                  GoRoute(
                    path: 'documents/:documentId',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) {
                      return DocumentViewerPage(
                        controller: documentLibraryController,
                        documentId: state.pathParameters['documentId']!,
                        documentNoteRepository: documentNoteRepository,
                        documentHighlightRepository:
                            documentHighlightRepository,
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.projects,
                builder: (context, state) {
                  return const PlaceholderPage(
                    icon: Icons.folder_outlined,
                    message: 'Projects will appear here once document features '
                        'are authorized and implemented.',
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.scanner,
                builder: (context, state) {
                  return const PlaceholderPage(
                    icon: Icons.document_scanner_outlined,
                    message:
                        'Document and QR scanning will be added in a later '
                        'authorized task.',
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.settings,
                builder: (context, state) {
                  return ValueListenableBuilder<bool>(
                    valueListenable: dynamicColorAvailable,
                    builder: (context, available, _) {
                      return SettingsPage(
                        controller: settingsController,
                        aiController: aiConfigurationController,
                        dynamicColorAvailable: available,
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.translator,
        builder: (context, state) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('Translator'),
              leading: Navigator.of(context).canPop()
                  ? const BackButton()
                  : IconButton(
                      tooltip: 'Go to Home',
                      onPressed: () => context.go(AppRoutes.home),
                      icon: const Icon(Icons.home_outlined),
                    ),
            ),
            body: TranslatorPage(
              controller: translatorController,
              aiController: aiConfigurationController,
              settingsController: settingsController,
              onOpenSettings: () => context.go(AppRoutes.settings),
            ),
          );
        },
      ),
    ],
  );
}

Widget _buildErrorPage(BuildContext context, GoRouterState state) {
  return Scaffold(
    key: const ValueKey<String>('app-route-error'),
    appBar: AppBar(title: const Text('Page not found')),
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(NexorSpacing.xxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.link_off, size: 48),
              const SizedBox(height: NexorSpacing.lg),
              const Text(
                "This link doesn't match a NEXOR screen.",
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: NexorSpacing.lg),
              FilledButton.icon(
                onPressed: () => context.go(AppRoutes.home),
                icon: const Icon(Icons.home_outlined),
                label: const Text('Go to Home'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
