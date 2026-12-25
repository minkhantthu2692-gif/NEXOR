# Blockers

## Open blockers

None for product or routing architecture. Pushing from this environment requires `git -c http.version=HTTP/1.1 push origin main` because default HTTP/2 push attempts previously failed to connect.

## Deferred / not authorized

- `APP-003` (app routing and deep links; ADR-031) is completed uncommitted in the local working tree over baseline `82940cf` (`origin/main`).
- Remote CI run status for commits through `82940cf` (and local uncommitted `APP-003`) has not been verified from this environment.
- No Android device/emulator was attached (`adb devices -l` was empty). `flutter build apk --debug --target-platform android-arm64` succeeded for `APP-003` (Gradle task reported 51.1s), producing `build/app/outputs/flutter-apk/app-debug.apk` (100,678,586 bytes, timestamp 12/25/2026 9:29:12 PM) with the merged `nexor` scheme intent filter, but on-device cold/warm intent delivery was not verified.
- User authorization is required before committing, pushing, or proceeding to any new task.
