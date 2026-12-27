# ADR-006: Design token and theme strategy

- Status: Accepted; extended by ADR-042 for optional wallpaper-derived dynamic color schemes
- Date: 2026-12-24
- Related task: THEME-001 (dynamic color added by THEME-002; ADR-042)

## Decision

- All UI theming flows from `lib/design_system/` and the single brand seed color `NexorColors.seed` (`0xFF6750A4`).
- Colors are consumed through seed-derived Material 3 `ColorScheme` tonal roles for light and dark; components must not hardcode arbitrary colors.
- Typography uses Flutter's `Typography.material2021` for Android, resolved from the active color scheme brightness.
- Spacing, corner radii, and motion durations/easing are exposed as typed token classes (`NexorSpacing`, `NexorRadii`, `NexorMotion`).
- Component themes are configured once in `NexorTheme.light()` / `NexorTheme.dark()`; `MaterialApp` uses `ThemeMode.system`.
- The Material 3 Expressive easing curve (`Curves.easeInOutCubicEmphasized`) is the standard motion curve. Flutter 3.47's stable SDK does not expose a separate Expressive theme flag, so the foundation uses Material 3 defaults plus centralized component themes.

## Rationale

Centralized tokens keep screens consistent, make light/dark and future dynamic-color support tractable, and give later feature tasks a stable contract instead of one-off styling. Starting from a seed color ensures all Material tonal roles stay coordinated.

## Consequences

- New component themes and tokens belong in `lib/design_system/` and should be added only when authorized by a task.
- Dynamic wallpaper color is now implemented by ADR-042: Android 12+ tonal palettes are mapped to complete Material 3 schemes with the brand seed as fallback and remain opt-in through Settings. Custom fonts, brand iconography, and Expressive-specific component variants remain deferred.
- Changing the seed color or token scales later is a deliberate design-system change with visual impact across the app.
