# ADR-042: Wallpaper-derived dynamic color and responsive theme selector

- Status: Accepted
- Date: 2026-12-27
- Related task: THEME-002
- Related ADRs: ADR-006, ADR-012, ADR-031, ADR-041

## Context

NEXOR already persists `dynamicColorEnabled` in `AppSettings`, exposes a Dynamic color switch in Settings, and ships a seed-based Material 3 theme in `NexorTheme`. ADR-006 and ADR-012 deferred wallpaper color until real Android support existed, leaving the switch permanently disabled with a "Not yet available" subtitle. The user authorized implementing a native wallpaper-derived color system and polishing the Settings theme selector to be full-width and taller, scaled to the device.

Android 12 (API 31) exposes wallpaper-derived tonal palettes as platform color resources (`system_accent1/2/3`, `system_neutral1/2`) at 13 tonal stops. No first-party or third-party Flutter plugin was already admitted, and model/theme contracts must stay decoupled from Flutter widgets where they are pure data.

## Decision

- Add a dependency-free core contract in `lib/core/theme/dynamic_color.dart`: an immutable, validated `DynamicColorPalettes` value holding `primary`, `secondary`, `tertiary`, `neutral`, and `neutralVariant`; each palette contains exactly 13 opaque ARGB colors ordered by ascending Material tones `[0, 10, 20, 30, 40, 50, 60, 70, 80, 90, 95, 99, 100]`. Add `DynamicColorSource` and an `UnsupportedDynamicColorSource` fallback.
- Read Android palettes through a custom Kotlin `MethodChannel` (`com.nexor.universal_document_studio/dynamic_color`, method `readPalettes`) implemented by `DynamicColorBridge.kt` and attached in `MainActivity` beside `SecureStorageBridge`. The bridge returns explicit error `dynamic_color_unavailable` if resources cannot be read; on pre-API 31 it returns `null`; the handler is only important on API 31+.
- Add `AndroidDynamicColorSource` in `lib/platform/theme/android_dynamic_color_source.dart`. Missing plugin, platform exceptions, malformed payloads, and invalid palettes resolve to `null` so the app falls back to the brand seed scheme. Palette values are never logged.
- Add `NexorDynamicColors` in `lib/design_system/theme/nexor_dynamic_colors.dart`. It maps dynamic tonal palettes to complete Material 3 `ColorScheme` roles for light and dark using standard tone pairings. Roles whose tones are not published by Android (for example surfaces at tones 4, 6, 12, 17, 22, 24, 87, 92, 94, 96, 98) interpolate between adjacent neutral stops. Error roles come from the brand-seed baseline schemes; fixed roles use the same light tonal values in both brightnesses.
- Extend `NexorTheme.light()` and `NexorTheme.dark()` with optional `ColorScheme` parameters so all existing centralized component themes consume the active dynamic scheme. Preserve seed-derived defaults when no scheme is supplied.
- Extend `NexorApp` with an optional `DynamicColorSource` (default `UnsupportedDynamicColorSource`). It reads palettes on startup and on `AppLifecycleState.resumed`, exposes availability through a `ValueListenable<bool>` consumed by the Settings route, and applies dynamic light/dark schemes only when `dynamicColorEnabled` is true and palettes loaded. `lib/main.dart` is the sole production composition point passing `AndroidDynamicColorSource()`.
- Update `SettingsPage` Dynamic color behavior: the switch and section remain disabled when the platform cannot provide palettes; when available, the switch is interactive, reflects the persisted value, saves through the existing controller, and applies immediately at the app root. Copy states "Use colors from your wallpaper." when supported and "Not available on this device" otherwise.
- Polish the theme mode `SegmentedButton` to fill the card content width via `expandedInsets: EdgeInsets.zero`, use rounded-large segment shape, bold label styling, and a target height derived from the shortest viewport side: clamp `50 + (shortestSide - 360) * 0.04` to `[48, 60]`, then ensure at least the scaled label line height plus `NexorSpacing.xxl`. Vertical segment padding is derived from the target height and scaled label line height, with a minimum of `NexorSpacing.xs`; horizontal padding is `NexorSpacing.xs`. Labels scale and the control expands in height if large accessibility text must wrap rather than clipping text.
- No new Flutter, Dart, or Android dependencies, permissions, or persisted schema changes. No network access or secrets are involved.

## Rationale

A small method channel matches the existing `SecureStorageBridge` pattern, avoids adding a plugin for one platform capability, and keeps palette parsing testable without Android. Validating a 13-stop palette contract at the core boundary lets the design system produce predictable Material roles and fail closed to the brand theme on unsupported or malformed platform data. Making availability a listenable rather than a one-time boolean lets Settings stay honest while native palette loading completes asynchronously. Deriving selector height from viewport and text metrics makes the control intentionally more prominent on larger devices while remaining accessible on compact phones.

## Consequences

- On Android 12+ the app follows wallpaper tonal palettes when the user enables Dynamic color; on older Android versions, non-Android platforms in tests, or palette read failures, the seed-derived brand theme remains active and the Settings switch stays disabled.
- Android palette changes while the app is backgrounded are picked up on resume; changes made while the app remains foregrounded are not observed until the next resume unless another refresh is added later.
- Wallpaper colors are read from read-only platform resources; no user data is stored or transmitted and no API key or secret crosses the dynamic color channel.
- The bridge relies on Android's published tonal palettes; interpolated surface container tones approximate Material color utilities rather than embedding a full HCT/tonal-palette engine.
- `NexorApp` now optionally accepts a `DynamicColorSource`; tests default to the unsupported source so existing widget tests retain seed-derived colors.
- The Settings theme selector is full-width and targets 50–60 logical pixels of height on typical phones/tablets, growing further with accessibility text scaling. On extremely narrow widths at large text scale, labels may wrap and the control grows; no text is clipped or ellipsized.
- On-device visual validation requires an unlocked Android 12+ device; the validating device in this run was keyguard-locked, so verification relied on unit/widget tests, a debug APK build, and a successful install/launch.

## Validation notes

See `agent-system/handoffs/THEME-002.md` for commands actually run and their results.
