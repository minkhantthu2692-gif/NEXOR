# Active Tasks

None in progress. No new task is authorized.

`SCANNER-002` (Camera permission gateway, ADR-046) is implemented and validated locally (552 tests pass; focused 42; format/analyze clean; debug APK built) but is **uncommitted/unpushed**. It admits `permission_handler ^13.1.1`, adds the Android `CAMERA` permission and `compileSdk = 37`, and wires `CameraPermissionScannerGateway` in `lib/main.dart`. No camera preview, capture, QR decoding, or OCR was added; no device was attached for install/on-device checks.

`SCANNER-001` (Scanner page foundation, ADR-045) is pushed in `31f85b1`. Pushed history: `f88f420` (SCANNER-001 doc/state update), `31f85b1` (`SCANNER-001`), `24cde08` (doc/state update), `8c58d07` (Translator Home quick-action follow-up), `1dc26c6` (`TRANSLATOR-001`, `THEME-003`, dynamic-color normalization fix), `55dbfd3` (`THEME-002`).

Await explicit user authorization before committing/pushing SCANNER-002 or starting any next task.
