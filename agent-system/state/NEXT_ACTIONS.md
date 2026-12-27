# Suggested Next Actions (Not Authorized)

No tasks are currently authorized. Two tasks are complete locally and uncommitted/unpushed: `TRANSLATOR-001` (Translator feature; ADR-044; 524 tests total locally) and `THEME-003` (built-in Custom color palettes; ADR-043). The pre-existing uncommitted `AndroidDynamicColorSource` signed-ARGB normalization change is also in the working tree. Latest pushed commit is `55dbfd3` (`THEME-002` plus `AI-002`, `AI-001`, `EDITOR-005`).

Suggested next tasks (awaiting user authorization):
1. Review the uncommitted `TRANSLATOR-001` and `THEME-003` diffs (and the pre-existing dynamic color adapter change) and explicitly authorize committing/pushing if desired.
2. On-device validation of the Translator destination (language search/recent/frequent picker, limit enforcement, prompt styles/custom prompts, history, copy/retry, real provider translation) and of Custom color settings/theme behavior.
3. Translator follow-ups subject to a new authorized task ID/scope: translate selected document text from the viewer, streaming/cancel, history management/search/clear, or separate detected-language display.
4. Other roadmap tasks: AI assistant execution, `STORAGE-004` (document database adapter / SAF import/export), content-editor follow-ups, or theme follow-ups (palette search/arbitrary seed colors).

Do not begin any task, commit, or push without explicit user instruction.
