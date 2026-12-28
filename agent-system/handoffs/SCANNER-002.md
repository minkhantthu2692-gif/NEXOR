# Handoff — SCANNER-002

- Status: completed locally, validated, and documented; **not committed or pushed** (no commit/push authorization for this task).
- Agent/tool: Buffy (Freebuff)
- Date: 2026-12-28

## Task fields

- ID and title: `SCANNER-002` — Camera permission gateway
- Objective: Add a camera package and the Android `CAMERA` permission, and make the runtime `ScannerGateway` report real camera-access states. No capture or decoding.
- Scope:
  - Admit `permission_handler ^13.1.1`.
  - Add `android.permission.CAMERA` and optional camera/autofocus `<uses-feature>` entries to `AndroidManifest.xml`, and set `compileSdk = 37` in `android/app/build.gradle.kts` (required by `permission_handler_android 14.2.1`).
  - Add pure-Dart `CameraPermissionSource`/`CameraPermissionState`, `PermissionHandlerCameraPermissionSource` (`lib/platform/scanner/`), and `CameraPermissionScannerGateway` (`lib/features/scanner/data/`).
  - Wire the real gateway in `lib/main.dart`; keep `UnavailableScannerGateway` as the `NexorApp` default.
  - Add tests for state mapping, messages, and error handling.
  - Update ADR, docs, state files, and handoff.
- Non-goals: camera preview, photo capture, QR decoding, OCR, saving scans, camera hardware detection, new Kotlin channels, settings schema changes, and on-device install/check.
- Dependencies: `permission_handler ^13.1.1` (resolves `permission_handler 13.1.1`, `permission_handler_android 14.2.1`, `permission_handler_platform_interface 4.5.0`, plus iOS/web/Windows federated packages in the lock). First new runtime package since `go_router`.
- Acceptance criteria (all met):
  - The app declares the Android `CAMERA` permission and checks/requests it through a real gateway.
  - The Scanner page shows real `denied` (`Allow camera access`), `permanentlyDenied` (Settings guidance), `granted`, and `unavailable` states, with honest messages.
  - `ScannerController` and `ScannerPage` behavior is unchanged; no capture, preview, or QR decoding is added.
  - Tests, format, analyzer, and debug APK build pass.

## Files changed

New by this task:
- `lib/features/scanner/domain/camera_permission_source.dart`
- `lib/features/scanner/data/camera_permission_scanner_gateway.dart`
- `lib/platform/scanner/permission_handler_camera_permission_source.dart`
- `test/features/scanner/data/camera_permission_scanner_gateway_test.dart`
- `test/platform/scanner/permission_handler_camera_permission_source_test.dart`
- `docs/decisions/ADR-046-camera-permission-gateway-and-permission-handler-admission.md`
- `agent-system/handoffs/SCANNER-002.md`

Modified by this task:
- `pubspec.yaml`, `pubspec.lock`
- `android/app/src/main/AndroidManifest.xml`, `android/app/build.gradle.kts`
- `lib/main.dart`, `lib/features/scanner/domain/scanner_contracts.dart` (doc comments only)
- `docs/ARCHITECTURE.md`, `docs/ROADMAP.md`, `docs/TECH_STACK.md`, `docs/PRODUCT_REQUIREMENTS.md`, `docs/SECURITY.md`, `README.md`, `quick-start-prompt.md`
- `agent-system/state/PROJECT_STATE.md`, `CURRENT_PHASE.md`, `CURRENT_TASK.md`, `ACTIVE_TASKS.md`, `BLOCKERS.md`, `NEXT_ACTIONS.md`

Not changed: `ScannerController`, `ScannerPage`, `lib/app/app.dart`, `lib/app/routing/app_router.dart`, settings documents, Kotlin sources, and existing feature behavior.

## Summary

- Domain: `CameraPermissionState { granted, denied, permanentlyDenied, restricted, unavailable }`; `CameraPermissionSource` with `checkPermission()` and `requestPermission()`; no capture or decoding.
- Platform: `PermissionHandlerCameraPermissionSource` maps `Permission.camera.status`/`.request()` via `mapCameraPermissionStatus`, with injectable status readers for tests.
- Data: `CameraPermissionScannerGateway` maps states to `ScannerAccess` with honest messages (`granted` says capture and QR scanning are not available in this build yet; `permanentlyDenied` points to Android Settings; errors/restricted → `unavailable`).
- Wiring: `lib/main.dart` passes `CameraPermissionScannerGateway(permissionSource: PermissionHandlerCameraPermissionSource())`; `NexorApp` keeps `UnavailableScannerGateway` as its default.
- Android: `CAMERA` permission plus optional camera/autofocus features; `compileSdk = 37` required by `permission_handler_android 14.2.1`.
- Tests: 6 new — 4 gateway mapping/message/error tests, 2 platform source mapping/injection tests.

## Validation actually run

- `dart format --output=none --set-exit-if-changed .`: passed (162 files, 0 changed).
- `flutter analyze`: passed (`No issues found!`).
- Focused tests: `flutter test test/features/scanner test/platform/scanner test/app/app_shell_test.dart test/app/app_routing_test.dart -r compact` passed (42 tests).
- `flutter test -r compact`: passed (552 tests: 6 new).
- `flutter build apk --debug --target-platform android-arm64`: passed (`build/app/outputs/flutter-apk/app-debug.apk`, 101,069,657 bytes). Maven Central was unreachable from this environment; the build used a temporary local Gradle init script that redirects Maven Central to the Aliyun public mirror. The script was removed after the build and is not committed.
- `aapt dump permissions` / `dump badging`: APK declares `android.permission.CAMERA`, optional camera and autofocus features, compileSdk 37, minSdk 24, targetSdk 36.
- Not run: adb install/launch and on-device permission checks (no device attached; `adb devices` was empty).

## Known limitations / blockers

- No on-device verification of the runtime permission dialog, denied → permanently denied transition, or Settings re-check. Android's `permission_handler` reports `permanentlyDenied` only from a request result, not from a status check.
- Camera hardware presence is not checked; `restricted` and plugin errors map to `unavailable`.
- No camera preview, capture, QR decoding, OCR, or scan saving yet. `Document scan` and `QR code scan` entries still only select a mode.
- The app now declares the camera permission and builds with `compileSdk = 37`; the build environment needs access to Maven Central (or a mirror) to resolve `permission_handler` dependencies on a clean cache.

## Documentation and state updated

- Added ADR-046; updated `docs/ARCHITECTURE.md`, `docs/ROADMAP.md`, `docs/TECH_STACK.md`, `docs/PRODUCT_REQUIREMENTS.md`, `docs/SECURITY.md`, `README.md`, `quick-start-prompt.md`, and all `agent-system/state/*` files.

## Remaining work within this task

- Commit/push and on-device validation require explicit user instruction.

## Suggested next task (not authorized)

- Commit and push SCANNER-002, then validate camera permission states on an Android device; or a camera preview/capture or QR decoding task (may need another package and explicit approval).

**Required final state: STOPPED — waiting for user instruction.**
