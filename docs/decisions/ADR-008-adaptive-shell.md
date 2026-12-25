# ADR-008: Adaptive app shell breakpoint

- Status: Accepted
- Date: 2026-12-24
- Related task: APP-002

> Extension (APP-003; ADR-031): both adaptive layouts now switch `StatefulNavigationShell` branches through the router; responsive detection, the 600px breakpoint, and shared navigation presentation are unchanged.

## Decision

- Add the window-size token `NexorBreakpoints.compactMaxWidth = 600` with `isCompact(width)` (`width < 600`).
- Compact widths use the bottom Material 3 `NavigationBar`; widths of 600px and above use a `NavigationRail` with `NavigationRailLabelType.all`, a leading `SafeArea`, and a `VerticalDivider` before the body.
- Both layouts share the same `AppDestination` selection state, app bar, and `IndexedStack` body so destination content and state remain consistent across layout changes.
- Responsive detection uses `LayoutBuilder` constraints rather than device type or `MediaQuery` heuristics.

## Rationale

Material 3 adaptive navigation uses bottom navigation on compact windows and a rail on wider windows. `LayoutBuilder` makes the shell testable and correct for split-screen/resizable windows. The 600px threshold matches the compact window-size class.

## Consequences

- Tests can verify compact and expanded layouts by setting the test surface size.
- Medium and expanded layouts currently share one rail presentation; extended rail/drawer variants can be added later if needed.
- Router/deep-link adoption remains a separate future decision; this ADR does not introduce routing packages.
