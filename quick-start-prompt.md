# NEXOR – Quick-Start Prompt (re-install / fresh agent)

## 0️⃣ Copy-paste prompt for a new AI agent

Copy the whole block below into a new agent session. It is safe to use as-is.

````text
Continue the NEXOR repository from its current state.

Repository: https://github.com/minkhantthu2692-gif/NEXOR.git (branch main)
Latest pushed commit on origin/main: 1dc26c6 (feat: add translator and custom color palettes (TRANSLATOR-001, THEME-003); also contains the Android signed-ARGB dynamic-color normalization fix)
Previous pushed commit: 55dbfd3 (THEME-002; also contains EDITOR-005, AI-001, AI-002).
IMPORTANT: One follow-up change is complete locally but uncommitted/unpushed:
- The Translator entry moved from shell navigation to a Home quick action button. /translator is a top-level full-screen route above the shell, not a navigation destination.
It has implementation, tests, docs, state, and handoff updates locally (total 526 tests locally). No commit/push authorization was given for this follow-up. A fresh clone from origin/main has 524 tests. Check git status before assuming a clean tree; do not discard uncommitted work.

Before doing anything:
1. Read AGENTS.md, then agent-system/BOOTSTRAP.md, agent-system/WORKFLOW.md, and agent-system/TASK_PROTOCOL.md.
2. Read all files in agent-system/state/ (PROJECT_STATE.md, CURRENT_TASK.md, CURRENT_PHASE.md, ACTIVE_TASKS.md, BLOCKERS.md, NEXT_ACTIONS.md).
3. Read agent-system/handoffs/TRANSLATOR-001.md and docs/decisions/ADR-044-translator-feature-and-byok-translation-engine.md first (latest local change), then agent-system/handoffs/THEME-003.md and ADR-043, ADR-042, ADR-041, and older handoffs/ADRs if needed.
4. Run git status --short --branch and git log --oneline -5 to confirm the code matches the state.

Hard rules:
- No task is currently authorized. Do not start any task, commit, or push unless the user explicitly authorizes it for the current task.
- Implement ONE task only, and only after the user gives its task ID and a short description.
- If the user has not given a task yet, ask for exactly one task ID and description (or whether to commit/push the completed local follow-up), then stop.
- Do not add dependencies without recorded approval in docs/TECH_STACK.md.
- Use Material 3 only. Keep data local. No secrets in code, logs, tests, or git. Never store API keys in KeyValueStore/shared_preferences; use SecretStore.
- Do not hardcode AI model catalogs; discover models from provider APIs.
- Do not use hardcoded colors in UI; use theme colorScheme roles and design tokens. Built-in palette seed definitions live only in lib/core/theme/color_palettes.dart.
- Do not claim a check passed unless you ran it and saw the result.

Current state:
- Translator Home quick-action follow-up (uncommitted/unpushed): removed AppDestination.translator so shell navigation is Home, Projects, Scanner, Settings; /translator is a top-level full-screen route above the shell with its own app bar (Back when pushed, Go to Home on a cold deep link); DocumentLibraryPage has a Material 3 Translator quick action button wired in app_router.dart; nexor://translator still normalizes. 2 new app tests; 526 total tests pass; flutter analyze clean; dart format clean. No APK rebuild or on-device check for this follow-up.
- TRANSLATOR-001 and THEME-003 are committed/pushed in 1dc26c6. TRANSLATOR-001 adds lib/features/translator/{domain,data,application,presentation}: pure-Dart language catalog (Auto Detect + 44 languages, searchable picker with Recent/Frequently used/All), 14 categorized built-in prompt styles plus custom prompts, local schema-v1 history (app.translator.history; max 100) and custom prompts (app.translator.prompts), ByokTranslationEngine (translator task override or global default model via AiConfigurationController; API keys from SecretStore via readProviderApiKey; Gemini generateContent and OpenAI-style chat completions through AiHttpPostTransport; typed non-secret errors), pure-Dart TranslatorController, Material 3 TranslatorPage plus language and prompt pickers, and AppSettings.translatorInputLimit (default 6000, bounds 100–50000) with Settings dialog. No new dependencies, permissions, Kotlin channels, or settings schema bump. No on-device visual/touch validation and no live provider network requests.
- THEME-003 adds pure-Dart ColorPalette/ColorPalettes with 20 built-in seed-color palettes (default purple), NexorCustomColors light/dark schemes, AppSettings customColorEnabled/customColorPaletteId, SettingsController setters, dynamic → custom → brand precedence, and SettingsPage Custom color switch and palette selector.
- Prior committed/pushed work includes THEME-002 (dynamic color + responsive theme selector; ADR-042), EDITOR-005, AI-001, AI-002, DOCUMENT-024, EDITOR-001, and earlier document features.
- Working tree is NOT clean: modified shell/router/Home library page, tests, docs, state, and handoff for the Translator Home quick-action follow-up. No task is in progress; no task is authorized.

When the user gives a task, do this:
1. Restate the task ID, scope, and acceptance criteria in a short plan. Ask one focused question if the scope is unclear.
2. Mark the task in progress in agent-system/state/CURRENT_TASK.md.
3. Implement only that task with Clean Architecture and the existing code style.
4. Add unit/widget tests in test/ matching existing style.
5. Update relevant docs (docs/ARCHITECTURE.md, docs/ROADMAP.md, docs/SECURITY.md, docs/TECH_STACK.md, docs/DESIGN_SYSTEM.md, README.md). Update the ADR if an architectural decision changes.
6. Run the quality gates and report the real results:
   dart format --output=none --set-exit-if-changed .
   flutter analyze
   flutter test -r compact   (526 tests locally; 524 at pushed 1dc26c6)
   flutter build apk --debug (when UI or platform/Kotlin code changes)
7. Update agent-system/state/*, write agent-system/handoffs/<TASK-ID>.md, and refresh quick-start-prompt.md.
8. Commit and push only if the user explicitly authorized it for this task:
   git -c http.version=HTTP/1.1 push origin main
   Then verify with: git ls-remote origin refs/heads/main
9. Report: task ID, scope, files changed, summary, validation commands and results, docs updated, known limits, remaining work, and the next suggested task. Then STOP and wait for the user.

Suggested next tasks (not authorized): commit/push the Translator Home quick-action follow-up; on-device validation of the Home quick action, Translator page, and Custom color settings; translator follow-ups (translate document text from viewer, streaming/cancel, history management); AI assistant execution; STORAGE-004 (document database adapter or SAF import/export); content-editor follow-ups.
````

## 1️⃣ Get the repo

```powershell
git clone https://github.com/minkhantthu2692-gif/NEXOR.git
cd NEXOR
git checkout main          # remote main has 1dc26c6; the Translator Home quick-action follow-up is not pushed yet
```

If continuing in the existing local workspace instead, keep the uncommitted follow-up changes and review `git status` first.

## 2️⃣ Install deps & run quality gates

```powershell
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze               # → "No issues found!"
flutter test -r compact       # → 526 tests pass locally with follow-up (524 at pushed 1dc26c6)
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

- PROJECT_STATE.md – `TRANSLATOR-001`, `THEME-003`, and the dynamic-color normalization fix pushed in `1dc26c6`; the Translator Home quick-action follow-up complete locally and uncommitted; latest pushed commit `1dc26c6`.
- CURRENT_TASK.md – no task authorized; follow-up complete locally but uncommitted.
- CURRENT_PHASE.md – Phase 9 Translator feature complete; Translator now opened from a Home quick action rather than shell navigation.
- NEXT_ACTIONS.md – suggestions only: commit/push follow-up, on-device validation, translator follow-ups, AI assistant execution, `STORAGE-004`, or content-editor follow-ups.
- `agent-system/handoffs/TRANSLATOR-001.md` + `docs/decisions/ADR-044-translator-feature-and-byok-translation-engine.md` – latest local change; `agent-system/handoffs/THEME-003.md` + `docs/decisions/ADR-043-custom-color-palettes.md` – previous task.

## 4️⃣ (Optional) Start a new explicit task

The user must authorize ONE task (ID + short description), for example:

```text
Task ID: TRANSLATOR-002
Description: Translate selected document text from the viewer.
```

Or explicitly authorize committing/pushing the completed local follow-up before starting anything else.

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
