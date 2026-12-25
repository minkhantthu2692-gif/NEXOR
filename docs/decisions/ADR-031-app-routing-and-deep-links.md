# ADR-031: App routing and deep links

- Status: Accepted
- Date: 2026-12-25
- Related task: APP-003

## Context

APP-001 and APP-002 rendered the four destinations with `AppShell`-owned `IndexedStack` index state, and DOCUMENT-006 through DOCUMENT-017 pushed `DocumentViewerPage` with a local `MaterialPageRoute`. There was no router, no per-destination navigation stack, no URL/route identity for destinations or documents, and no Android deep-link intent filter. The roadmap and `docs/TECH_STACK.md` listed routing as a future evaluation item.

The app needs a router so destinations and the document viewer have stable locations, the shell preserves one stack per destination, and external links can open an existing destination or a locally stored document. Deep links are untrusted input: they may only select a known destination or load a document through the existing repository boundary.

## Decision

- Adopt `go_router ^14.8.1` (resolved `14.8.1`) for app routing. It is a pure-Dart Flutter package from the Flutter authors (`flutter/packages`), BSD-3-Clause, with no native plugin, network, permission, or storage behavior. It adds no Android API requirement and resolves only Dart/SDK transitive packages (`collection`, `logging`, `meta`, `flutter_web_plugins`).
- Use `MaterialApp.router` with `GoRouter` created once in `NexorApp` (`lib/app/routing/app_router.dart`) and disposed by the app root. `NexorApp` keeps manual constructor injection for both controllers and accepts an optional `initialLocation` for deterministic tests; platform deep links use Flutter's default route information provider.
- Use `StatefulShellRoute.indexedStack` with one branch per `AppDestination` (`/home`, `/projects`, `/scanner`, `/settings`) so each destination keeps its own navigation stack. `AppShell` becomes a stateless layout over `StatefulNavigationShell`; compact `NavigationBar` and expanded `NavigationRail` switch branches with `goBranch`.
- Keep the document viewer above the shell on the root navigator as the child route `/home/documents/:documentId` of the Home branch with `parentNavigatorKey` set to the root navigator key. This preserves the Home library underneath the viewer for cold-start deep links and back navigation.
- Define canonical locations and deep-link normalization in `lib/app/routing/app_routes.dart`:
  - canonical in-app locations: `/home`, `/projects`, `/scanner`, `/settings`, and `/home/documents/<percent-encoded document id>`;
  - custom scheme: `nexor://documents/<percent-encoded document id>`, `nexor://documents` (Home library), and `nexor://home|projects|scanner|settings`;
  - in-app aliases: `/` and `/documents` resolve to `/home`; `/documents/<id>` redirects to `/home/documents/<id>`; trailing slashes are removed;
  - document IDs are decoded from inbound paths and re-encoded with `Uri.encodeComponent`, preserving reserved characters, spaces, and slashes in IDs;
  - unknown paths, hosts, and malformed encodings are not normalized and render a Material 3 "Page not found" error page with a "Go to Home" action;
  - redirects drop query/fragment data and never reflect untrusted link text in the error page.
- Keep the documents feature independent of the app routing layer. `DocumentLibraryPage` accepts an optional `onOpenDocument` callback; the routed Home builder supplies a callback that pushes `AppRoutes.document(document.id)`. When the callback is absent (existing widget tests and standalone use), the page retains its local `MaterialPageRoute` fallback.
- Configure Android in `AndroidManifest.xml` with a `VIEW`/`DEFAULT`/`BROWSABLE` intent filter for the `nexor` scheme on the exported `MainActivity` and explicit `flutter_deeplinking_enabled=true`; the existing `singleTop` launch mode remains. The app declares no new permissions, hosts, or HTTP App Links.
- Non-goals: browser/web routing, HTTPS App Links/domain verification, arbitrary external file or content opening, authentication gates, analytics/telemetry, nested viewer routes beyond one document, or changes to the document model, codec, repository, controllers, settings, or viewer behavior.

## Rationale

`StatefulShellRoute.indexedStack` directly matches the existing shell requirement for persistent per-destination state while giving each destination a real route and stack. Placing the viewer as a root-navigator child of Home ensures a cold-start document link has a real library screen behind it and a back action that lands somewhere meaningful. Normalizing `nexor://` links into the same canonical path tree avoids a second navigation model and lets path aliases share one matcher.

`go_router` is the Flutter ecosystem router named in the tech stack direction and removes the substantial custom Navigator 2.0 delegate/parser and route-restoration code that would otherwise be needed. Version `14.8.1` is selected because it integrates with this app's `package:flutter/material.dart` `MaterialApp` tree; newer 18.x releases resolve separate `material_ui`/`cupertino_ui` packages and were not adopted for this task. Custom `RouterDelegate`/`RouteInformationParser` and Navigator 1 named routes were considered but rejected: the former adds more bespoke shell/deep-link state handling, and the latter does not provide persistent per-destination stacks or declarative deep-link restoration as cleanly.

## Consequences

- Destination switches and document opens now have stable route identities, and deep links can open Home, Projects, Scanner, Settings, the library, or a specific local document on cold and warm starts.
- Each destination keeps its navigation stack across shell switches; tapping the selected destination returns that branch to its initial location.
- A document deep link loads through `DocumentLibraryController.loadDocument`; a missing, corrupt, or unsupported document shows the existing viewer error state with Retry and back. Back from a deep-linked viewer returns to the Home library.
- External links use a custom scheme that other apps could also claim; the app treats all link input as untrusted and only maps it to known routes or local repository IDs. No document content or link text is logged by routing.
- The Android manifest now exposes a browsable `nexor://` entry point; HTTP/HTTPS App Links, universal links, and browser fallback pages remain unimplemented. No on-device intent delivery test was run because no device/emulator was attached.
- `go_router 14.8.1` is pinned by the pubspec constraint; upgrading to 18.x requires a deliberate Material integration review. The documents library retains its local `MaterialPageRoute` fallback for direct widget tests and non-routed embeddings.

## Validation notes

- `flutter pub add --offline go_router@^14.8.1`: resolved and added `go_router 14.8.1` from the local pub cache.
- `dart format --output=none --set-exit-if-changed .`: passed, 72 files, 0 changed.
- `flutter analyze`: passed, `No issues found!`.
- `flutter test -r compact`: passed, 259 tests (251 prior + 8 new routing tests: 2 unit + 6 widget tests).
- `flutter build apk --debug --target-platform android-arm64`: passed (Gradle task 51.1s), producing `build/app/outputs/flutter-apk/app-debug.apk` (100,678,586 bytes, timestamp 12/25/2026 9:29:12 PM); the merged packaged manifest contains the `nexor` VIEW/BROWSABLE intent filter and `flutter_deeplinking_enabled=true`.
- No Android device/emulator was attached (`adb devices -l` empty), so on-device cold/warm `nexor://` intent delivery and tap handling were not executed.
