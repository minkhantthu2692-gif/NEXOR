# Design System

## Implemented foundation (THEME-001)

The centralized design system lives in `lib/design_system/` and is exported through `lib/design_system/design_system.dart`.

- `tokens/nexor_colors.dart`: brand seed color `0xFF6750A4` and seed-derived Material 3 `ColorScheme` builders for light and dark.
- `tokens/nexor_spacing.dart`: spacing scale `xxs` (2) through `huge` (48).
- `tokens/nexor_radii.dart`: radius scale `extraSmall` (4), `small` (8), `medium` (12), `large` (16), `extraLarge` (28), `full` (999).
- `tokens/nexor_motion.dart`: fast/medium/slow durations and Material 3 Expressive easing curves (`Curves.easeInOutCubicEmphasized`).
- `tokens/nexor_breakpoints.dart`: window-size breakpoint token (`compactMaxWidth = 600`) and `isCompact(width)` helper.
- `theme/nexor_typography.dart`: Material 3 2021 typography resolved for the active color scheme brightness.
- `theme/nexor_theme.dart`: `NexorTheme.light()` and `NexorTheme.dark()` returning configured Material 3 `ThemeData` with app bar, card, chip, dialog, filled button, navigation bar, input decoration, snack bar, tooltip, divider, progress indicator, and text selection themes.

`lib/app/app.dart` (`NexorApp`) wires `NexorTheme.light()` / `NexorTheme.dark()` with the persisted theme mode (SETTINGS-002). The app shell in `lib/app/shell/` consumes the theme, `NexorSpacing`, and `NexorBreakpoints`: compact widths (< 600) use a bottom `NavigationBar`, while wider layouts use a Material 3 `NavigationRail` alongside a vertical divider. The Home destination renders `DocumentLibraryPage` (DOCUMENT-004), which uses the centralized theme roles, spacing, cards, typography, and Material localizations for loading, error, empty, list, and stale-refresh states. DOCUMENT-005 adds a Material 3 extended floating action button ("New document"), a title-prompt `AlertDialog` with a labelled `TextFormField` and validation error, and SnackBar feedback for creation outcomes. DOCUMENT-006 makes document cards tappable (with a trailing chevron) and adds a `DocumentViewerPage` with a Material 3 `Scaffold`/`AppBar` titled "Document", standard back navigation, a 760px-reading-width layout, title/section/body typography, metadata and error/empty-content cards, and no content-editing controls. DOCUMENT-007 adds a viewer app-bar edit icon with tooltip ("Rename document"), a prefilled Material 3 "Rename document" `AlertDialog` with title validation, an app-bar progress indicator while saving, and non-destructive SnackBar feedback; rename is hidden when the library is not ready. DOCUMENT-008 adds a viewer app-bar delete icon with tooltip ("Delete document") and a destructive Material 3 confirmation `AlertDialog` that names the document, uses error-colored icon/button roles, and warns that deletion cannot be undone; delete is hidden when the library is not ready or another mutation is pending, and success returns to the library. DOCUMENT-009 adds a viewer app-bar contents icon (`Icons.toc`, tooltip "Table of contents") when titled sections exist; it opens a Material 3 modal bottom sheet with a drag handle, "Contents" header, and `Icons.notes_outlined` `ListTile` rows for titled sections, then scrolls the reading column to the chosen section using `NexorMotion.medium` and `NexorMotion.standard`. The contents action remains hidden during viewer loading/error and rename/delete busy states, and documents without titled sections omit it. DOCUMENT-010 adds a viewer app-bar search icon (`Icons.search`, tooltip "Search document", selected icon `Icons.close`) when visible paragraph text exists; it toggles a fixed panel with a Material 3 `SearchBar`, clear icon button, live status ("Type to search this document", "No matches", or the current match count), and previous/next icon buttons with disabled states and tooltips, using surface/outlineVariant roles and live-region status semantics. Selecting a match scrolls the reading column with `NexorMotion.fast`/`NexorMotion.standard`. DOCUMENT-011 highlights matched text in rich text spans using `secondaryContainer`/`onSecondaryContainer` for other matches and `primaryContainer`/`onPrimaryContainer` with `FontWeight.w600` for the current match, preserving original casing; clearing, closing, or a no-match query removes the spans. DOCUMENT-012 makes each highlighted occurrence a separate match count and previous/next stop with wrap-around, applying the `primaryContainer`/`onPrimaryContainer`/`w600` emphasis only to the current occurrence and using `secondaryContainer`/`onSecondaryContainer` for all others, while continuing to scroll to the containing paragraph anchor. The search panel is hidden during loading/error and rename/delete busy states except for an already-open read-only panel.

Not yet implemented (deferred): dynamic wallpaper color, custom font families, custom brand iconography, full Material Expressive component variants beyond SDK defaults, and deeper navigation/routing beyond the in-shell destination stack and the viewer's single `MaterialPageRoute` push. Tests live in `test/design_system/nexor_theme_test.dart`, `test/features/documents/presentation/document_library_page_test.dart`, `test/features/documents/application/new_document_factory_test.dart`, and `test/features/documents/application/document_renamer_test.dart`; delete dialog and table-of-contents coverage lives in `test/features/documents/presentation/document_library_page_test.dart`, and delete persistence coverage in `test/app/app_document_library_test.dart`.

## Non-negotiable visual language

Google Material 3 / Material Expressive only. Use Flutter Material widgets and a centralized design system. Do not mix Cupertino, Bootstrap/web UI, glassmorphism, neumorphism, or unrelated component libraries.

## Flexible design decisions

Reference images are conceptual, not exact specifications. Agents may:
- reorganize screen layouts and information hierarchy;
- improve labels, terminology, and microcopy;
- add useful More/overflow menus, contextual toolbars, dialogs, and secondary actions;
- improve spacing, responsiveness, accessibility, and navigation;
- recommend or add missing controls when they directly support the authorized task.

## Controlled design decisions

Any new UI must use the app's Material color roles, typography, shapes, states, elevation, motion, and component conventions. Do not introduce arbitrary decorative styles or one-off colors.

## Color system

Use Material tonal roles rather than changing only a single primary color. Support light/dark schemes and seed-derived tonal palettes. Dynamic wallpaper colors should be used where Android provides them and should have a graceful fallback. Custom palettes should generate coordinated roles for primary, secondary, tertiary, error, surface, outline, and fixed roles.

## Accessibility

Support text scaling, contrast, semantics, touch target sizing, keyboard navigation where relevant, and reduced motion preferences. The viewer contents action has a tooltip, its bottom sheet supports drag-handle and back dismissal, and section titles remain tappable `ListTile` rows; the contents menu does not yet highlight the current section. The paragraph search action/controls have tooltips, disabled states, and live-region occurrence status; matched text uses themed container/on-container colors, only the current occurrence adds a bold weight cue, and previous/next move through every highlighted occurrence before wrapping. Reduced-motion preference enforcement remains deferred.
