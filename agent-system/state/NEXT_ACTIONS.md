# Suggested Next Actions (Not Authorized)

No tasks are currently authorized. `AI-002` AI Configuration Settings UI polish (presentation-only; no ADR/new dependencies) is complete locally (implementation, tests, docs, state, handoff) with 460 total tests passing, but the changes are uncommitted and unpushed — no commit/push authorization was given for this task. `AI-001` optional BYOK AI configuration (ADR-041; 455-test baseline) and `EDITOR-005` paragraph add/remove (ADR-040) are also complete locally and uncommitted/unpushed. `DOCUMENT-024` (ADR-039) remains the latest pushed feature at `d24f368` (state/handoff follow-up `8a6003f`); previous pushed features include `EDITOR-001` (`aa4867f`; ADR-038) and `DOCUMENT-023` (`5c5acd6`; ADR-037).

Suggested next tasks (awaiting user authorization):
1. Review the uncommitted `EDITOR-005`, `AI-001`, and `AI-002` diffs and explicitly authorize committing/pushing any or all if desired (for example, `AI-001` + `AI-002` as the AI settings feature plus its polish).
2. On-device validation of the viewer/editor and AI settings on an Android device/emulator, including the polished AI settings layout/accessibility/keyboard, Android Keystore encryption/decryption, and real provider model discovery with user-supplied test keys when available.
3. Phase 9 AI execution primitives (for example an assistant or translator task wired to the configured global default/overrides) subject to a new authorized task ID/scope, or `STORAGE-004` (document database adapter / SAF import/export).
4. A new content-editing feature beyond paragraph text, alignment, and add/remove (split/merge/reorder, rich formatting, or cleanup of notes/highlights orphaned by paragraph deletion), subject to a new authorized task ID/scope.

Do not begin any task, commit, or push without explicit user instruction.
