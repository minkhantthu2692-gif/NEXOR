# NEXOR – Quick-Start Prompt (re-install / fresh agent)

## 0️⃣ Copy-paste prompt for a new AI agent

Copy the whole block below into a new agent session. It is safe to use as-is.

````text
Continue the NEXOR repository from its current state.

Repository: https://github.com/minkhantthu2692-gif/NEXOR.git (branch main)
Latest pushed commit on origin/main: 55dbfd3 (THEME-002: implement dynamic color system and polish theme selector full-width responsive; also contains completed EDITOR-005, AI-001, and AI-002 work)
Previous pushed feature/docs commits include 8a6003f (DOCUMENT-024 handoff/state) and d24f368 (DOCUMENT-024; ADR-039).
IMPORTANT: Two completed tasks are uncommitted and unpushed in the local working tree:
- THEME-003 (built-in Custom Color Palette System UI and visibility behavior; ADR-043).
- TRANSLATOR-001 (Translator feature per PRODUCT_REQUIREMENTS, BYOK translation engine; ADR-044).
Both have implementation, tests, docs, state, and handoffs complete locally (total 524 tests locally). Also present in the working tree is a pre-existing uncommitted signed-32-bit ARGB normalization change in lib/platform/theme/android_dynamic_color_source.dart and its test; it existed before THEME-003 and is not part of either task. No commit/push authorization was given. Check git status before assuming a clean tree; do not discard uncommitted work. A fresh clone from origin/main has 476 tests locally until THEME-003 (493 tests) and TRANSLATOR-001 (524 tests) are committed and pushed.

Before doing anything:
1. Read AGENTS.md, then agent-system/BOOTSTRAP.md, agent-system/WORKFLOW.md, and agent-system/TASK_PROTOCOL.md.
2. Read all files in agent-system/state/ (PROJECT_STATE.md, CURRENT_TASK.md, CURRENT_PHASE.md, ACTIVE_TASKS.md, BLOCKERS.md, NEXT_ACTIONS.md).
3. Read agent-system/handoffs/TRANSLATOR-001.md and docs/decisions/ADR-044-translator-feature-and-byok-translation-engine.md first (latest local task), then agent-system/handoffs/THEME-003.md and ADR-043, ADR-042, ADR-041, and older handoffs/ADRs if needed.
4. Run git status --short --branch and git log --oneline -5 to confirm the code matches the state.

Hard rules:
- No task is currently authorized. Do not start any task, commit, or push unless the user explicitly authorizes it for the current task.
- Implement ONE task only, and only after the user gives its task ID and a short description.
- If the user has not given a task yet, ask for exactly one task ID and description (or whether to commit/push the completed local work), then stop.
- Do not add dependencies without recorded approval in docs/TECH_STACK.md.
- Use Material 3 only. Keep data local. No secrets in code, logs, tests, or git. Never store API keys in KeyValueStore/shared_preferences; use SecretStore.
- Do not hardcode AI model catalogs; discover models from provider APIs.
- Do not use hardcoded colors in UI; use theme colorScheme roles and design tokens. Built-in palette seed definitions live only in lib/core/theme/color_palettes.dart.
- Do not claim a check passed unless you ran it and saw the result.

Current state:
- TRANSLATOR-001 (ADR-044) is complete locally but uncommitted and unpushed. Adds lib/features/translator/{domain,data,application,presentation} with a pure-Dart language catalog (Auto Detect + 44 languages, searchable picker with Recent/Frequently used/All), 14 categorized built-in prompt styles plus custom prompts, local schema-v1 history (app.translator.history; max 100) and custom prompts (app.translator.prompts) repositories, ByokTranslationEngine (translator task override or global default model via AiConfigurationController; API keys from SecretStore via readProviderApiKey; Gemini generateContent and OpenAI-style chat completions through new AiHttpPostTransport; typed non-secret errors), pure-Dart TranslatorController (language/prompt selection, limit enforcement before requests, translate/retry/retryEntry, history warnings), Material 3 TranslatorPage plus language and prompt pickers, new Translator shell destination at /translator and nexor://translator, and AppSettings.translatorInputLimit (default 6000, bounds 100–50000) with Settings dialog. No new dependencies, permissions, Kotlin channels, or settings schema bump. 31 new tests; 524 total tests pass; flutter analyze clean; dart format clean (151 files, 0 changed); flutter build apk --debug --target-platform android-arm64 passed. No on-device visual/touch validation and no live provider network requests.
- THEME-003 (built-in Custom Color Palette System UI and visibility behavior; ADR-043) is complete locally but uncommitted and unpushed. Adds pure-Dart ColorPalette/ColorPalettes with 20 built-in seed-color palettes (default purple), NexorCustomColors light/dark ColorScheme.fromSeed schemes, AppSettings customColorEnabled/customColorPaletteId stored independently in schema-v1 settings JSON, SettingsController setters, dynamic → custom → brand precedence, SettingsPage Appearance Custom color switch with preview/subtitle, AnimatedSize palette list reveal/collapse, and 20 selectable Material ListTile rows with split-circle preview, tonal swatches, and primaryContainer selection highlight. 17 new tests (493 total at that point).
- THEME-002 (dynamic color + responsive theme selector; ADR-042), EDITOR-005 (ADR-040), AI-001 (ADR-041), AI-002 (presentation-only AI settings UI polish), DOCUMENT-024 (ADR-039), EDITOR-001 (ADR-038), and earlier document features are committed/pushed (latest commit 55dbfd3 for THEME-002 + AI-002 + AI-001 + EDITOR-005).
- Working tree is NOT clean: modified/untracked code, tests, ADRs, docs, state, and handoffs for TRANSLATOR-001 and THEME-003, plus the pre-existing uncommitted AndroidDynamicColorSource normalization change. No task is in progress; no task is authorized.

When the user gives a task, do this:
1. Restate the task ID, scope, and acceptance criteria in a short plan. Ask one focused question if the scope is unclear.
2. Mark the task in progress in agent-system/state/CURRENT_TASK.md.
3. Implement only that task with Clean Architecture and the existing code style.
4. Add unit/widget tests in test/ matching existing style.
5. Update relevant docs (docs/ARCHITECTURE.md, docs/ROADMAP.md, docs/SECURITY.md, docs/TECH_STACK.md, docs/DESIGN_SYSTEM.md, README.md). Add a new ADR if an architectural decision changes.
6. Run the quality gates and report the real results:
   dart format --output=none --set-exit-if-changed .
   flutter analyze
   flutter test -r compact   (currently 524 tests locally; 476 at pushed 55dbfd3)
   flutter build apk --debug (when UI or platform/Kotlin code changes)
7. Update agent-system/state/*, write agent-system/handoffs/<TASK-ID>.md, and refresh quick-start-prompt.md.
8. Commit and push only if the user explicitly authorized it for this task:
   git -c http.version=HTTP/1.1 push origin main
   Then verify with: git ls-remote origin refs/heads/main
9. Report: task ID, scope, files changed, summary, validation commands and results, docs updated, known limits, remaining work, and the next suggested task. Then STOP and wait for the user.

Suggested next tasks (not authorized): explicitly commit/push the completed THEME-003 and TRANSLATOR-001 work (and decide on the pre-existing AndroidDynamicColorSource change); on-device validation of Translator with a real provider and of Custom color settings; translator follow-ups (translate document text from viewer, streaming/cancel, history management); AI assistant execution; STORAGE-004 (document database adapter or SAF import/export); content-editor follow-ups beyond paragraph text, alignment, and add/remove.
````

## 1️⃣ Get the repo

```powershell
git clone https://github.com/minkhantthu2692-gif/NEXOR.git
cd NEXOR
git checkout main          # remote main has 55dbfd3 (THEME-002 plus EDITOR-005, AI-001, AI-002); THEME-003 and TRANSLATOR-001 are not pushed yet
```

If continuing in the existing local workspace instead, keep the uncommitted `THEME-003` and `TRANSLATOR-001` changes (and the pre-existing `AndroidDynamicColorSource` change) and review `git status` first.

## 2️⃣ Install deps & run quality gates

```powershell
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze               # → "No issues found!"
flutter test -r compact       # → 524 tests pass locally with THEME-003 + TRANSLATOR-001 (476 at pushed 55dbfd3)
```

## 3️⃣ Verify the task state

```powershell
cat agent-system\BOOTSTRAP.md
cat agent-system\WORKFLOW.md
cat agent-system\state\PROJECT_STATE.md
cat agent-system\state\CURRENT_TASK.md
cat agent-system\state\CURRENT_PHASE.md
cat agent-system\state\ACTIVE_TASKS.md
cat agent-system\state\BLOCKERS.md
cat agent-system\state\NEXT_ACTIONS.md
```

You should see:

- PROJECT_STATE.md – `TRANSLATOR-001` (Translator feature; ADR-044; 524 tests) is the last completed task locally, uncommitted and unpushed; `THEME-003` is also still uncommitted. Latest pushed commit `55dbfd3`.
- CURRENT_TASK.md – no task authorized; `TRANSLATOR-001` and `THEME-003` complete locally but uncommitted; note the pre-existing uncommitted `AndroidDynamicColorSource` normalization change.
- CURRENT_PHASE.md – Phase 9 initial Translator feature complete via `TRANSLATOR-001`; `THEME-003` local.
- NEXT_ACTIONS.md – suggestions only: review/commit local work, on-device validation, translator follow-ups, AI assistant execution, `STORAGE-004`, or content-editor follow-ups.
- `agent-system/handoffs/TRANSLATOR-001.md` + `docs/decisions/ADR-044-translator-feature-and-byok-translation-engine.md` – latest local task; `agent-system/handoffs/THEME-003.md` + `docs/decisions/ADR-043-custom-color-palettes.md` – previous local task.

## 4️⃣ (Optional) Start a new explicit task

The user must authorize ONE task (ID + short description), for example:

```text
Task ID: TRANSLATOR-002
Description: Translate selected document text from the viewer.
```

Or explicitly authorize committing/pushing the completed local work before starting anything else.

## 5️⃣ Handy one-liners

```powershell
# Show current task / phase
(gc agent-system\state\CURRENT_TASK.md).Trim()
(gc agent-system\state\CURRENT_PHASE.md).Trim()

# List uncommitted changes
git status --short

# Re-run tests after any edit
flutter test -r compact
```
