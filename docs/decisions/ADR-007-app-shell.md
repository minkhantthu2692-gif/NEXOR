# ADR-007: App shell and navigation baseline

- Status: Accepted
- Date: 2026-12-24
- Related task: APP-001

> Extension (APP-003; ADR-031): the destination switch moved from local `AppShell` index state to `go_router` `StatefulShellRoute.indexedStack` with per-destination branches and deep links; `AppShell` now renders a `StatefulNavigationShell` while preserving the Material 3 navigation layouts described here.

## Decision

- The application root lives in `lib/app/app.dart` as `NexorApp`, configuring `MaterialApp` with `NexorTheme.light()` / `NexorTheme.dark()`, `ThemeMode.system`, app title `NEXOR`, and `home: const AppShell()`.
- `lib/main.dart` is a thin bootstrap only (`runApp(const NexorApp())`).
- The shell lives in `lib/app/shell/app_shell.dart` and uses an `AppDestination` enum (Home, Projects, Scanner, Settings) rendered through a Material 3 `NavigationBar` plus an `IndexedStack` so destination state is preserved while switching.
- The app bar title follows the selected destination; the search action is shown only on Home. Projects, Scanner, and Settings render neutral placeholder pages with no product features.
- No router or state-management package is adopted for this task. Destination selection is local `StatefulWidget` state.

## Rationale

The product needs a stable Material 3 shell before feature screens exist. `NavigationBar` + `IndexedStack` uses only the Flutter SDK, keeps destinations alive across switches, and avoids choosing a routing/state library prematurely. Extracting `NexorApp` from `main.dart` establishes the `lib/app/` composition root required by the documented architecture.

## Consequences

- Feature screens can be added as shell destinations or routed flows later; introducing `go_router` or another router will replace the local index state.
- Adaptive layouts (for example `NavigationRail` on wide screens), deep links, and per-tab navigation stacks remain future tasks.
- The shell contains placeholder pages only; no document, scanner, AI, or settings functionality is implied.
