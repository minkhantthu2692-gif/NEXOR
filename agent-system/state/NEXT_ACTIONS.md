# Suggested Next Actions (Not Authorized)

1. `DOCUMENT-015` — Add a slim Material 3 reading-progress indicator to the viewer header: derive scroll progress from the existing viewer `ScrollController` (treating a non-scrollable document as fully visible/complete), show an accessible progress indicator under the app bar while the viewer is ready, update it on scrolling, contents jumps, and search navigation, preserve the current-section app-bar title, contents current-section highlighting, search counts/navigation/highlighting, rename, delete, loading/error/Retry, empty-content, stale-library availability, and pending-mutation behavior, and add widget tests for progress changes and documents without titled sections or scrollable overflow. No page navigation, in-sheet search/filter, editor, replace, import/export, AI, cloud sync, or new dependencies.

This is a suggestion only. No agent may begin it without a separate user instruction.
