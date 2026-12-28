# ADR-045: Scanner page foundation and camera access contract

- Status: Accepted
- Date: 2026-12-28
- Related task: SCANNER-001
- Related ADRs: ADR-002, ADR-007, ADR-031

## Context

`docs/PRODUCT_REQUIREMENTS.md` lists "Document and QR scanner" as a primary module, and Phase 10 of `docs/ROADMAP.md` covers scanner, TTS, browser integration, and utilities. The Scanner shell destination was only a `PlaceholderPage` that said scanning would be added in a later task. The project has no camera package, no camera permission in `android/app/src/main/AndroidManifest.xml`, and no capture, QR decoding, or OCR implementation.

The user selected the scanner page foundation as the first scanner task. The approved scope is the Material 3 Scanner page with Document scan and QR scan entries, honest camera/permission states, and pure-Dart scanner contracts, with no new package or permission.

## Decision

- Add a pure-Dart scanner feature module under `lib/features/scanner/` with `domain/`, `application/`, and `presentation/` slices. No `data/` slice exists yet.
- Domain contracts (`domain/scanner_contracts.dart`):
  - `ScanMode { document, qr }`.
  - `ScannerAccessStatus { unavailable, denied, permanentlyDenied, granted }`.
  - `ScannerAccess` carrying the status and an optional non-secret gateway message, with named constructors for each status.
  - `ScannerGateway` contract with `checkAccess()` (no prompt) and `requestAccess()` (must not capture or save anything).
  - `UnavailableScannerGateway` default implementation. It reports `unavailable` with an honest message for both calls and never prompts, touches hardware, or adds a permission.
- Application (`application/scanner_controller.dart`): pure-Dart `ScannerController` owns `ScannerStatus { checking, ready, error }`, the current `ScannerAccess`, the selected `ScanMode`, request-in-progress state, and non-secret error messages. It ignores concurrent `checkAccess()` calls and ignores `requestAccess()` before the access check is ready. Gateway exceptions become typed, generic messages. It does not capture images or read QR codes.
- Presentation (`presentation/scanner_page.dart`): Material 3 `ScannerPage` replaces the placeholder on the Scanner shell destination (`/scanner`). It shows:
  - an intro card stating that scans stay on the device;
  - Document scan and QR code scan entries (selectable `ListTile` cards with keys);
  - a status card for checking, unavailable, denied (`Allow camera access` calls `requestAccess()`), permanently denied (Android Settings guidance and `Check again`), granted, and error states (with `Check again`);
  - request error text below the card when `requestAccess()` fails.
  It uses theme `ColorScheme` roles and design tokens only, with no hardcoded colors.
- Wiring: `NexorApp` accepts an optional `scannerGateway` (default `UnavailableScannerGateway`), creates and disposes `ScannerController`, runs `checkAccess()` on startup, and passes the controller to `createNexorRouter`. The `/scanner` branch renders `ScannerPage`. `lib/main.dart` is unchanged because the default gateway is honest. `AppDestination` remains Home, Projects, Scanner, and Settings, and `nexor://scanner` normalization is unchanged.
- Non-goals: camera capture, camera permission, image/QR processing, OCR, saving scanned documents into the library, new packages, Android manifest changes, document import/export, and platform channels.

## Rationale

A scanner page without a camera implementation must not pretend to scan. A small gateway boundary separates the page and controller from the platform hardware and permission APIs. The default gateway reports an honest unavailable state, so the app ships with no new dependency or permission, and a future authorized task can add a camera-backed gateway and permission without changing the page or controller state model. Keeping the controller pure Dart allows tests with fake gateways and keeps domain logic free of Flutter and platform imports.

## Consequences

- In this build the Scanner tab explains that camera capture is not available and asks for no permission. The Document scan and QR code scan entries show the planned modes and can be selected, but no capture starts.
- When a future task adds a camera gateway, the existing checking, denied, permanently denied, granted, and error UI states are ready to show real results.
- No user data, camera access, network access, logs, or new permissions are added by this task.
- Real camera and permission behavior is unverified on-device; tests use fake gateways only.

## Validation notes

See `agent-system/handoffs/SCANNER-001.md` for commands actually run and their results.
