# ADR-043: Built-in custom color palettes and visibility behavior

- Status: Accepted
- Date: 2026-12-27
- Related task: THEME-003
- Related ADRs: ADR-006, ADR-010, ADR-012, ADR-042

## Context

THEME-002 (ADR-042) added Android 12+ wallpaper-derived dynamic color and a responsive theme-mode selector. `PRODUCT_REQUIREMENTS.md` still listed complete Material tonal-role custom palettes as a Settings requirement, and the user authorized a built-in Custom Color Palette System UI plus explicit visibility behavior: a clear Custom color enable/disable switch, a palette list hidden by default, smooth reveal/collapse, preservation of the selected palette across disabled and theme/dynamic-color switches, and a selected-palette preview when the list is hidden.

No custom palette architecture existed yet. The app already derives complete Material 3 light/dark schemes from seed colors (`NexorColors`, `NexorTheme`) and from wallpaper palettes (`NexorDynamicColors`), and persists settings as schema-versioned JSON.

## Decision

- Add pure-Dart palette definitions in `lib/core/theme/color_palettes.dart`: immutable `ColorPalette` (`id`, `name`, opaque ARGB `seedColor`) and `ColorPalettes` with 20 built-in popular palettes, default `purple` matching the NEXOR brand seed, `isKnown`, and `byId` fallback to the default.
- Add `NexorCustomColors` in `lib/design_system/theme/nexor_custom_colors.dart` with `light(palette)` and `dark(palette)` calling `ColorScheme.fromSeed` with the palette seed. `NexorTheme.light/dark` accepts the resulting schemes unchanged. UI palette previews derive from the same definitions and generated light scheme; no component hardcodes palette colors.
- Extend `AppSettings` with `customColorEnabled` (default `false`) and `customColorPaletteId` (default `ColorPalettes.defaultPaletteId`) as independent fields. Persist both within the existing schema-version-1 settings JSON: missing fields fall back to defaults for backward compatibility, and `KeyValueSettingsRepository` rejects non-string or unknown palette IDs with `InvalidSettingsException`.
- Extend `SettingsController` with `setCustomColorEnabled` and `setCustomColorPaletteId`; the latter rejects unknown IDs without saving. Disabling Custom color never changes the selected palette.
- In `NexorApp`, select the active light/dark schemes with this precedence: wallpaper dynamic colors when Dynamic color is enabled and palettes are actually available, then the enabled Custom color palette, then the brand-seed `NexorColors` schemes. Dynamic color enabled on an unsupported or failing source therefore falls back to Custom color or the brand seed. Dynamic color and Custom color persisted state never overwrite each other.
- In `SettingsPage`'s Appearance card, keep the Dynamic color switch and add a Custom color `SwitchListTile` with a split-circle preview and subtitle naming the selected palette (including when disabled or while Dynamic color is active). Wrap the built-in palette selector in `AnimatedSize` so it is hidden by default, revealed smoothly when enabled, and collapsed when disabled without clearing the selected palette.
- Render the 20 palettes as selectable Material `ListTile` rows inside the vertically scrollable Settings list: split-circle preview, palette name, five small tonal swatches generated from the palette's generated scheme, and a selected highlight using `primaryContainer`/`onPrimaryContainer` plus Material selection feedback. Use only `ColorScheme` roles and existing design tokens.
- No new Dart/Flutter/Android dependencies, permissions, or platform channels. No settings schema version bump.

## Rationale

Seed-based definitions keep palette data, previews, and generated schemes consistent and avoid hardcoded colors in widgets. Independent persisted fields directly satisfy the requirement that visibility state and selected palette state do not couple. Reusing `ColorScheme.fromSeed` keeps custom palettes aligned with Material 3 and automatically supports light, dark, and System theme modes. Precedence that favors available wallpaper colors preserves the existing Dynamic color behavior while giving a clear, deterministic fallback chain.

## Consequences

- Users can choose from 20 built-in palettes; switching Dynamic color, Custom color, or theme mode never loses the selected palette.
- Existing schema-v1 settings payloads without the new fields still load with defaults; unknown or malformed palette IDs produce a recoverable settings load error.
- Dynamic color remains a separate option and still communicates availability; on unsupported devices or palette read failures it falls back to the enabled custom palette, then the brand seed.
- Changing palette while Dynamic color is active updates the stored selection but the wallpaper scheme remains visually active; the Settings subtitle states this.
- Palette definitions are built-in only; arbitrary user-entered seeds, palette editing, and runtime palette-change observation remain out of scope.
- On-device visual/touch verification was not performed in this task (no attached emulator/device interaction); widget tests cover visibility, selection, persistence, dark/light scheme application, and dynamic-color precedence.

## Validation notes

See `agent-system/handoffs/THEME-003.md` for commands actually run and their results.
