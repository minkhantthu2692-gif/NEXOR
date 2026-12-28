# ADR-046: Camera permission gateway and permission_handler admission

- Status: Accepted
- Date: 2026-12-28
- Related task: SCANNER-002
- Related ADRs: ADR-045, ADR-031

## Context

ADR-045 introduced the pure-Dart scanner contracts, `ScannerController`, and
`ScannerPage` with honest camera-access states. The runtime app used
`UnavailableScannerGateway`, so it always reported `unavailable` and asked for
no permission. The user authorized SCANNER-002 to add a camera package and the
Android `CAMERA` permission and make the real gateway report real camera-access
states, with no capture or decoding yet.

Camera permission status and requests need Android runtime permission handling.
Implementing that with a custom Kotlin `MethodChannel` was possible, but the
admitted `permission_handler` plugin already provides reliable status and
request results, including permanent denial, with a small Dart API.

## Decision

- Admit `permission_handler ^13.1.1` (resolves `permission_handler 13.1.1`,
  `permission_handler_android 14.2.1`, `permission_handler_platform_interface
  4.5.0`, and sibling platform packages). It is MIT-licensed, actively
  maintained, local-only, and adds no network permission or service.
- Add `<uses-permission android:name="android.permission.CAMERA"/>` and
  optional `<uses-feature>` entries for camera and autofocus
  (`android:required="false"`) to `android/app/src/main/AndroidManifest.xml`.
  No other Android permission is added. `android/app/build.gradle.kts` sets
  `compileSdk = 37` (previously Flutter's default 36) because
  `permission_handler_android 14.2.1` requires compileSdk 37.
- Add pure-Dart `CameraPermissionSource` and
  `CameraPermissionState { granted, denied, permanentlyDenied, restricted,
  unavailable }` under `lib/features/scanner/domain/`.
- Add `PermissionHandlerCameraPermissionSource` under `lib/platform/scanner/`
  that maps `Permission.camera.status` and `Permission.camera.request()` to
  `CameraPermissionState`, with injectable status readers for tests.
- Add `CameraPermissionScannerGateway` under `lib/features/scanner/data/` that
  implements `ScannerGateway` over `CameraPermissionSource`. It maps states to
  `ScannerAccess` values with honest non-secret messages, reports errors and
  unavailable platforms as `unavailable`, and never opens the camera, captures,
  or decodes. A granted permission is reported as granted, and the message says
  capture and QR scanning are not available in this build yet.
- `lib/main.dart` passes `CameraPermissionScannerGateway(
  permissionSource: PermissionHandlerCameraPermissionSource())` to `NexorApp`.
  `NexorApp` keeps `UnavailableScannerGateway` as its default for tests and
  builds without a platform permission source. `ScannerController` and
  `ScannerPage` are unchanged.
- On Android, `permission_handler` reports `permanentlyDenied` only from a
  request result, never from a status check. After a denial, `Check again`
  reports `denied`; pressing `Allow camera access` and denying again moves the
  page to the permanent-denial guidance.

## Rationale

A status/request permission package gives honest checking, request, and
permanent-denial results without a custom permission-request activity bridge.
Keeping the permission source behind a pure-Dart contract lets the gateway and
controller be tested without a device or plugin, and keeps the door open for a
camera or QR package in a later authorized task.

## Consequences

- The Scanner page now reports real permission state on Android: `denied` shows
  `Allow camera access`, permanent denial shows the Android Settings guidance,
  and `granted` states that capture and QR scanning are not available yet.
- The app declares the camera permission and optional camera features. Devices
  without a camera can still install the app.
- Camera hardware presence is not checked separately, and no camera preview,
  photo capture, QR decoding, or OCR exists yet. `restricted` and plugin errors
  map to `unavailable`.
- No new storage, network access, logging of user content, Kotlin channel, or
  settings schema change is added.

## Validation notes

See `agent-system/handoffs/SCANNER-002.md` for commands actually run and their
results.
