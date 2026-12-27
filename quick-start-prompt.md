# NEXOR – Quick-Start Prompt (re-install / fresh agent)

## 0️⃣ Copy-paste prompt for a new AI agent

Copy the whole block below into a new agent session. It is safe to use as-is.

````text
Continue the NEXOR repository from its current state.

Repository: https://github.com/minkhantthu2692-gif/NEXOR.git (branch main)
Latest pushed commit on origin/main: 8a6003f (docs: record DOCUMENT-024 handoff and state)
Latest pushed feature commit: d24f368 (feat: add free text-selection highlights in the viewer (DOCUMENT-024; ADR-039))
Previous pushed feature commits: aa4867f (EDITOR-001; ADR-038), 5c5acd6 (DOCUMENT-023; ADR-037), a287fcc (DOCUMENT-022; ADR-036), d2d4384 (DOCUMENT-021; ADR-035), 9b7f651 (DOCUMENT-020; ADR-034), 0431ca4 (DOCUMENT-019; ADR-033), and 560cbf7 (DOCUMENT-018; ADR-032).
IMPORTANT: Four completed tasks are uncommitted and unpushed in the local working tree:
- EDITOR-005 (add/remove paragraphs in the editor; ADR-040),
- AI-001 (optional BYOK AI configuration in Settings, Android Keystore secret storage, live model discovery, global default, optional per-task overrides; ADR-041),
- AI-002 (presentation-only Material 3/Expressive polish of the AI Configuration Settings UI; no ADR/new dependencies), and
- THEME-002 (Android 12+ wallpaper-derived dynamic color via dependency-free Kotlin DynamicColorBridge, NexorDynamicColors scheme mapping, availability-gated Settings switch, and full-width viewport-responsive theme selector; ADR-042).
All four have implementation, tests, docs, state, and handoffs complete locally. No commit/push authorization was given for any of them. Check git status before assuming a clean tree; do not discard uncommitted work. A fresh clone from origin/main contains DOCUMENT-024/377 tests until the user authorizes committing and pushing (475 tests locally with EDITOR-005 + AI-001 + AI-002 + THEME-002).

Before doing anything:
1. Read AGENTS.md, then agent-system/BOOTSTRAP.md, agent-system/WORKFLOW.md, and agent-system/TASK_PROTOCOL.md.
2. Read all files in agent-system/state/ (PROJECT_STATE.md, CURRENT_TASK.md, CURRENT_PHASE.md, ACTIVE_TASKS.md, BLOCKERS.md, NEXT_ACTIONS.md).
3. Read agent-system/handoffs/THEME-002.md first (latest local task) and docs/decisions/ADR-042-dynamic-color-and-responsive-theme-selector.md, then agent-system/handoffs/AI-002.md, agent-system/handoffs/AI-001.md and docs/decisions/ADR-041-ai-byok-configuration-and-model-routing.md, then agent-system/handoffs/EDITOR-005.md and docs/decisions/ADR-040-paragraph-add-and-remove.md, then agent-system/handoffs/DOCUMENT-024.md. Read older handoffs/ADRs if needed.
4. Run git status --short --branch and git log --oneline -5 to confirm the code matches the state.

Hard rules:
- No task is currently authorized. Do not start any task, commit, or push unless the user explicitly authorizes it for the current task.
- Implement ONE task only, and only after the user gives its task ID and a short description.
- If the user has not given a task yet, ask for exactly one task ID and description (or whether to commit/push the completed EDITOR-005, AI-001, AI-002, and/or THEME-002 work), then stop.
- Do not add dependencies without recorded approval in docs/TECH_STACK.md.
- Use Material 3 only. Keep data local. No secrets in code, logs, tests, or git. Never store API keys in KeyValueStore/shared_preferences; use SecretStore.
- Do not hardcode AI model catalogs; discover models from provider APIs.
- Do not use hardcoded colors in UI; use theme colorScheme roles and design tokens.
- Do not claim a check passed unless you ran it and saw the result.

Current state:
- THEME-002 (dynamic color + responsive theme selector; ADR-042) is complete locally but uncommitted and unpushed. Adds pure-Dart DynamicColorPalettes/DynamicColorSource contracts, dependency-free AndroidDynamicColorSource + Kotlin DynamicColorBridge (API 31+, system_accent1/2/3 + system_neutral1/2, 13 published tones, null/seed fallback), NexorDynamicColors light/dark Material 3 role mapping with surface-tone interpolation and brand-seed error roles, optional runtime ColorScheme parameters on NexorTheme.light/dark, NexorApp lifecycle palette loading on startup/resume with ValueListenable availability, enabled Dynamic color switch with immediate theme application, and a full-width SegmentedButton theme selector targeting 50–60 px height scaled by shortest viewport side and accessibility text metrics. No new dependencies or settings-schema changes. 15 new tests; 475 total tests pass; flutter analyze clean; dart format clean (126 files); flutter build apk --debug passed (18.8s). APK installed and MainActivity launched on attached Android 15 device (2312DRAABC) behind a locked keyguard; visual on-device verification was not completed.
- AI-002 (presentation-only AI Configuration Settings UI polish; no ADR/new dependencies) is complete locally but uncommitted and unpushed. Redesigns lib/features/ai/presentation/ai_settings_section.dart using only semantic theme roles/tokens: hero and section structure, provider cards with icon badges and status pills (Active/Needs attention/Untested/Not configured), provider overflow menu for Refresh models/Remove provider, structured key rows with health icons/actions, global default card, collapsible Override Models with task picker add and direct remove, searchable model picker (label/model ID/provider label, clear, no-results state), selectable add-provider type rows, accessible confirmations, and compact dark-theme coverage. No domain/controller/repository/gateway/storage/schema changes. 5 new widget tests; 460 total tests pass; flutter analyze clean; dart format clean (119 files); flutter build apk --debug passed (174,177,165 bytes).
- AI-001 (optional BYOK AI configuration in Settings; ADR-041) is complete locally but uncommitted and unpushed. Adds pure-Dart SecretStore contract + AndroidKeystoreSecretStore over MethodChannel with Kotlin SecureStorageBridge (AndroidKeyStore AES-GCM; ciphertext-only app-private native prefs), schema-v1 non-secret AI configuration under app.ai.configuration, providers Gemini/OpenRouter/Groq/configurable OpenAI-compatible HTTPS/loopback endpoints, multiple API keys per provider with health metadata, key testing, live model discovery over dart:io HTTP with no bundled catalog, global default model + optional per-task overrides (assistant/translator/editor), and Material 3 AiSettingsSection inside SettingsPage. 66 new tests at completion (455 total baseline).
- EDITOR-005 (add/remove paragraphs in the editor; ADR-040) is complete locally but uncommitted and unpushed. Adds pure-Dart DocumentContentEditor.addParagraph/removeParagraph with injectable paragraph ID generator, per-section Add paragraph action, actionable empty-document add card targeting the first section, per-paragraph Delete paragraph icon, structural dirty tracking with explicit save, and no document schema bump (schema stays version 2). 12 new tests (8 unit + 4 widget).
- DOCUMENT-024 (free text-selection highlights in the viewer; ADR-039) is complete, committed as d24f368, and pushed to origin/main (state/handoff follow-up 8a6003f). Adds per-paragraph SelectionArea/SelectionListener, whitespace-trimmed/clamped range normalization, and a selection-toolbar Highlight selection/Remove selection highlight action reusing the existing highlight editor/repository.
- EDITOR-001 (paragraph text and alignment editing; ADR-038) is complete, committed as aa4867f, and pushed to origin/main. Adds ParagraphAlignment enum (start/center/end) on ParagraphBlock, schemaVersion 2 codec with v1 read path, DocumentContentEditor use case, DocumentEditorPage, viewer edit action + alignment rendering.
- DOCUMENT-023 (saved text-range highlights; ADR-037) as 5c5acd6, DOCUMENT-022 (whole-paragraph highlights; ADR-036) as a287fcc, DOCUMENT-021 (multiple notes per paragraph; ADR-035) as d2d4384, DOCUMENT-020 (notes overview; ADR-034) as 9b7f651, and earlier tasks are pushed.
- Working tree is NOT clean: modified/untracked code, tests, docs, state, ADRs 038/040/041/042, handoffs, and AI/theme files for EDITOR-005, AI-001, AI-002, and THEME-002. No task is in progress; no task is authorized.

When the user gives a task, do this:
1. Restate the task ID, scope, and acceptance criteria in a short plan. Ask one focused question if the scope is unclear.
2. Mark the task in progress in agent-system/state/CURRENT_TASK.md.
3. Implement only that task with Clean Architecture and the existing code style.
4. Add unit/widget tests in test/ that match the existing test style (see test/features/documents/presentation/document_library_page_test.dart, test/features/ai/, and test/app/app_routing_test.dart).
5. Update the relevant docs (docs/ARCHITECTURE.md, docs/ROADMAP.md, docs/SECURITY.md, docs/TECH_STACK.md, docs/DESIGN_SYSTEM.md, README.md). Add a new ADR if an architectural decision changes.
6. Run the quality gates and report the real results:
   dart format --output=none --set-exit-if-changed .
   flutter analyze
   flutter test -r compact   (currently 475 tests locally; 377 at pushed 8a6003f)
   flutter build apk --debug (when UI or platform/Kotlin code changes)
7. Update agent-system/state/*, write agent-system/handoffs/<TASK-ID>.md, and refresh quick-start-prompt.md.
8. Commit and push only if the user explicitly authorized it for this task:
   git -c http.version=HTTP/1.1 push origin main
   Then verify with: git ls-remote origin refs/heads/main
9. Report: task ID, scope, files changed, summary, validation commands and results, docs updated, known limits, remaining work, and the next suggested task. Then STOP and wait for the user.

Suggested next tasks (not authorized): explicitly commit/push the completed EDITOR-005, AI-001, AI-002, and/or THEME-002 work if desired; on-device validation (dynamic color/theme selector after unlocking the attached device, Keystore, polished AI settings layout/accessibility, and real provider model discovery with user-supplied test keys); phase 9 AI execution primitives (assistant/translator) wired to the configured default/overrides; STORAGE-004 (document database adapter or SAF import/export); or a new content-editing feature beyond paragraph text, alignment, and add/remove (split/merge/reorder, rich formatting, or cleanup of notes/highlights orphaned by paragraph deletion).
````

## 1️⃣ Get the repo

```powershell
git clone https://github.com/minkhantthu2692-gif/NEXOR.git
cd NEXOR
git checkout main          # remote main has DOCUMENT-024 feature commit d24f368 and docs commit 8a6003f; EDITOR-005, AI-001, AI-002, and THEME-002 are not pushed yet
```

If continuing in the existing local workspace instead, keep the uncommitted `EDITOR-005`, `AI-001`, `AI-002`, and `THEME-002` changes and review `git status` first.

## 2️⃣ Install deps & run quality gates

```powershell
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze               # → "No issues found!"
flutter test -r compact       # → 475 tests pass locally with EDITOR-005 + AI-001 + AI-002 + THEME-002 (377 at pushed 8a6003f)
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

- PROJECT_STATE.md – `THEME-002` (dynamic color + responsive theme selector; ADR-042; 475 tests) is the last completed task locally, with `AI-002` (AI Configuration Settings UI polish), `AI-001` (BYOK AI configuration; ADR-041), and `EDITOR-005` (ADR-040) still uncommitted; all four unpushed. Latest pushed commit `8a6003f` (following `DOCUMENT-024` feature `d24f368`); 475 tests locally (377 at pushed state).
- CURRENT_TASK.md – last completed = `THEME-002` (local only and uncommitted); prior `AI-002`, `AI-001`, and `EDITOR-005` also uncommitted; no task authorized, no commit/push authorization for any of them.
- CURRENT_PHASE.md – phase 1 gained `THEME-002` dynamic color and responsive theme selector (ADR-042); phase 8 initial BYOK infrastructure/model discovery scope is complete via `AI-001` with presentation polish via `AI-002`; AI execution remains phase 9.
- NEXT_ACTIONS.md – suggestions only: review/commit `EDITOR-005`, `AI-001`, `AI-002`, and/or `THEME-002`, on-device validation (unlock attached device for dynamic color/theme selector visuals), phase 9 AI execution primitives with new authorization, `STORAGE-004`, or content-editing follow-up.
- `agent-system/handoffs/THEME-002.md` – full handoff for the last local task; `agent-system/handoffs/AI-002.md`, `agent-system/handoffs/AI-001.md`, and `agent-system/handoffs/EDITOR-005.md` also local-only; `agent-system/handoffs/DOCUMENT-024.md` for the last pushed task.

## 4️⃣ (Optional) Start a new explicit task

The user must authorize ONE task (ID + short description), for example:

```text
Task ID: STORAGE-004
Description: Add a document database adapter or SAF import/export.
```

Or explicitly authorize committing/pushing the completed `EDITOR-005`, `AI-001`, `AI-002`, and/or `THEME-002` work before starting anything else.

Then follow `AGENTS.md` and `agent-system/WORKFLOW.md`:

1. Confirm the task ID/scope/acceptance criteria in `agent-system/state/CURRENT_TASK.md`.
2. Implement only that task (Clean Architecture, Material 3 only, no unapproved dependencies).
3. Add tests in `test/` (match the style of `test/features/documents/presentation/document_library_page_test.dart`, `test/features/ai/`, and `test/app/app_routing_test.dart`).
4. Update the relevant docs (`docs/ARCHITECTURE.md`, `docs/ROADMAP.md`, `docs/SECURITY.md`, `docs/TECH_STACK.md`, `docs/DESIGN_SYSTEM.md`, `README.md`, and a new ADR if an architectural decision changes).
5. Run the quality gates (`dart format`, `flutter analyze`, `flutter test`, and debug APK build for UI/platform changes).
6. Commit and push only with explicit user authorization:
   `git -c http.version=HTTP/1.1 push origin main`
7. Write `agent-system/handoffs/<TASK-ID>.md`, refresh this file, update all `agent-system/state/*` files, and STOP.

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

## 6️⃣ Bottom line

1. Clone / pull to `main` (latest pushed commit `8a6003f`; latest pushed feature `d24f368`, tests 377 there). In the local workspace, uncommitted `EDITOR-005` + `AI-001` + `AI-002` + `THEME-002` changes bring the suite to 475 tests.
2. Run `flutter pub get` → `dart format` → `flutter analyze` → `flutter test` (475 with `EDITOR-005` + `AI-001` + `AI-002` + `THEME-002` present).
3. Read the state files (see list above), `agent-system/handoffs/THEME-002.md`, `docs/decisions/ADR-042-dynamic-color-and-responsive-theme-selector.md`, `agent-system/handoffs/AI-002.md`, `agent-system/handoffs/AI-001.md`, `docs/decisions/ADR-041-ai-byok-configuration-and-model-routing.md`, `agent-system/handoffs/EDITOR-005.md`, `docs/decisions/ADR-040-paragraph-add-and-remove.md`, and `agent-system/handoffs/DOCUMENT-024.md`.
4. Either stop (one-task-at-a-time rule) or get explicit authorization (including whether to commit/push `EDITOR-005`, `AI-001`, `AI-002`, and/or `THEME-002`) and continue.
