# ADR-011: Admit `shared_preferences` for persistent key/value storage

- Status: Accepted
- Date: 2026-12-24
- Related task: STORAGE-002

## Context

Settings are modeled and serialized in `SETTINGS-001`, but the only `KeyValueStore` implementation was an in-memory test double, so settings could not survive process restarts. `STORAGE-002` authorized dependency review and implementation of a persistent `KeyValueStore` adapter.

## Decision

- Admit `shared_preferences ^2.5.6` as the first third-party runtime dependency (Flutter Authors / flutter.dev, BSD-3-Clause), which resolves `shared_preferences_android 2.5.5` and federated/helper transitive packages.
- Declare `shared_preferences_platform_interface ^2.4.2` as a dev dependency for the in-memory async platform fake used in tests.
- Implement `SharedPreferencesKeyValueStore implements KeyValueStore` in `lib/platform/storage/shared_preferences_key_value_store.dart` over `SharedPreferencesAsync` (the plugin's async API, AndroidX DataStore-backed on Android in `shared_preferences_android 2.5.5`), not the legacy cached `SharedPreferences` API.
- Map `read`/`write`/`delete`/`keys` to `getString`/`setString`/`remove`/`getKeys`. `clear` removes only keys reported by `getKeys` using an explicit allow-list, following the plugin's guidance against clearing unrelated preferences.
- Do not store secrets in this adapter. It remains local, app-private, and unencrypted.

## Dependency admission checklist

- **Exact need:** persist non-secret app settings locally across restarts. Implementing and maintaining a custom platform channel (MethodChannel + Kotlin DataStore/SharedPreferences) would cost more than adopting the official Flutter-maintained plugin and would lack built-in Dart-side test fakes.
- **Maintenance/release activity:** maintained in `github.com/flutter/packages` by the Flutter team; latest present in this toolchain is `shared_preferences 2.5.6` / `shared_preferences_android 2.5.5`.
- **License:** BSD-3-Clause (Flutter Authors); transitive packages are Flutter/Dart team packages (BSD-style) or standard helpers (`web`, `ffi`, `jni`, `objective_c`, `path_provider_*`, `plugin_platform_interface`, etc.).
- **Android/Flutter compatibility:** `shared_preferences_android 2.5.5` declares Flutter >= 3.44.0 and Dart ^3.12.0; project toolchain is Flutter 3.47.8 / Dart 3.13.7. Uses AndroidX DataStore, JNI-based native helper packages appear transitively. **Not yet proven by a completed APK build:** `flutter build apk --debug` was attempted but timed out during Gradle execution in this environment (see Validation).
- **Offline/local behavior:** fully local; no network use or permissions added by project code; data stays in the app's private preferences/DataStore namespace until clear-data/uninstall.
- **Memory/binary impact:** 30 packages added to the resolution graph, mostly small federated platform implementations and native helpers; APK size impact unmeasured because Gradle did not finish. Only the Android implementation is expected to contribute to the Android artifact.
- **Security posture:** unencrypted app-private storage, not suitable for secrets/API keys; `clear` uses an allow-list of visible keys; Android auto-backup behavior is platform-default and should be considered before storing sensitive metadata.
- **Alternatives considered:** dependency-free custom MethodChannel + Kotlin preferences (deferred; more code and no Android validation yet); `InMemoryKeyValueStore` (test-only, not persistent); SQLite/Drift (heavier than needed for a few settings, remains the likely future document database); `flutter_secure_storage` (wrong purpose for non-secret settings).
- **Tests proving integration:** 9 adapter tests in `test/platform/storage/shared_preferences_key_value_store_test.dart` using `InMemorySharedPreferencesAsync`, including a `KeyValueSettingsRepository` round-trip through the platform fake. Full suite: 53 tests pass.

## Consequences

- Settings can now be persisted by composing `KeyValueSettingsRepository(SharedPreferencesKeyValueStore())`; app-root wiring is still a future task.
- The project now carries a plugin dependency and its transitive graph; future platform upgrades must keep Flutter/Dart versions compatible.
- Legacy Flutter `SharedPreferences` singleton data is not migrated; the async API uses its own DataStore namespace. The app has no prior shipped data to migrate.
- If the plugin proves incompatible or too heavy, the adapter boundary allows replacing it with a dependency-free Kotlin DataStore/SharedPreferences implementation behind the same `KeyValueStore` contract.

## Validation notes

- `dart format --output=none --set-exit-if-changed .` passed; `flutter analyze` passed; `flutter test` passed (53 tests).
- `flutter build apk --debug` did not complete within 900 seconds during Gradle (`assembleDebug`); no APK was produced and no Gradle errors were reported before timeout. Android runtime persistence therefore remains unverified on this environment/device.
