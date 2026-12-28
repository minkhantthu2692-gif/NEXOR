# NEXOR – Quick-Start Prompt (re-install / fresh agent)

## 0️⃣ Copy-paste prompt for a new AI agent

Copy the whole block below into a new agent session. It is safe to use as-is.

````text
Continue the NEXOR repository from its current state.

Repository: https://github.com/minkhantthu2692-gif/NEXOR.git (branch main)
Latest pushed commit on origin/main: 24cde08 (docs: record pushed Translator Home quick action (8c58d07))
Latest pushed feature commits: 8c58d07 (Translator Home quick action), 1dc26c6 (Translator feature and custom color palettes; also contains the Android signed-ARGB dynamic-color normalization fix), 55dbfd3 (THEME-002; also contains EDITOR-005, AI-001, AI-002).
IMPORTANT: One task is complete locally but uncommitted/unpushed:
- SCANNER-001 (Scanner page foundation; ADR-045): /scanner placeholder replaced with a Material 3 ScannerPage that has Document scan and QR code scan entries and honest camera-access states (checking, unavailable, denied, permanently denied, granted, error), backed by pure-Dart scanner contracts (ScanMode, ScannerAccessStatus, ScannerAccess, ScannerGateway, default UnavailableScannerGateway) and pure-Dart ScannerController. No camera package, permission, capture, QR decoding, or OCR.
It has implementation, tests (20 new; 546 total locally), docs, ADR-045, state, and handoff updates locally. No commit/push authorization was given for SCANNER-001. A fresh clone from origin/main has 526 tests. Check git status before assuming a clean tree; do not discard uncommitted work.

Before doing anything:
1. Read AGENTS.md, then agent-system/BOOTSTRAP.md, agent-system/WORKFLOW.md, and agent-system/TASK_PROTOCOL.md.
2. Read all files in agent-system/state/ (PROJECT_STATE.md, CURRENT_TASK.md, CURRENT_PHASE.md, ACTIVE_TASKS.md, BLOCKERS.md, NEXT_ACTIONS.md).
3. Read agent-system/handoffs/SCANNER-001.md and docs/decisions/ADR-045-scanner-page-foundation-and-camera-access-contract.md first (latest local change), then TRANSLATOR-001.md/ADR-044, THEME-003.md/ADR-043, ADR-042, ADR-041, and older handoffs/ADRs if needed.
4. Run git status --short --branch and git log --oneline -5 to confirm the code matches the state.

Hard rules:
- No task is currently authorized. Do not start any task, commit, or push unless the user explicitly authorizes it for the current task.
- Implement ONE task only, and only after the user gives its task ID and a short description.
- If the user has not given a task yet, ask for exactly one task ID and description (or whether to commit/push SCANNER-001), then stop.
- Do not add dependencies without recorded approval in docs/TECH_STACK.md. A camera or scanner package also needs permission approval.
- Use Material 3 only. Keep data local. No secrets in code, logs, tests, or git. Never store API keys in KeyValueStore/shared_preferences; use SecretStore.
- Do not hardcode AI model catalogs; discover models from provider APIs.
- Do not use hardcoded colors in UI; use theme colorScheme roles and design tokens. Built-in palette seed definitions live only in lib/core/theme/color_palettes.dart.
- Do not claim a check passed unless you ran it and saw the result.

Current state:
- SCANNER-001 (uncommitted/unpushed): added lib/features/scanner/{domain/scanner_contracts.dart, application/scanner_controller.dart, presentation/scanner_page.dart}. /scanner now renders ScannerPage with Document scan and QR code scan entries and honest camera-access states; NexorApp accepts optional scannerGateway (default UnavailableScannerGateway), owns/disposes ScannerController, and runs checkAccess() at startup. No package, permission, platform channel, capture, QR decoding, or OCR. format/analyze clean; 546 tests pass; no APK rebuild or on-device check.
- Translator Home quick-action follow-up (pushed in 8c58d07): removed AppDestination.translator so shell navigation is Home, Projects, Scanner, Settings; /translator is a top-level full-screen route above the shell with its own app bar (Back when pushed, Go to Home on a cold deep link); DocumentLibraryPage has a Material 3 Translator quick action button wired in app_router.dart; nexor://translator still normalizes. Debug APK rebuilt and installed on the USB device for that commit; no on-device visual/touch check.
- TRANSLATOR-001 and THEME-003 are committed/pushed in 1dc26c6. TRANSLATOR-001 adds lib/features/translator/{domain,data,application,presentation}: pure-Dart language catalog (Auto Detect + 44 languages, searchable picker with Recent/Frequently used/All), 14 categorized built-in prompt styles plus custom prompts, local schema-v1 history (app.translator.history; max 100) and custom prompts (app.translator.prompts), ByokTranslationEngine, pure-Dart TranslatorController, Material 3 TranslatorPage plus pickers, and AppSettings.translatorInputLimit (default 6000, bounds 100–50000) with Settings dialog. No new dependencies, permissions, Kotlin channels, or settings schema bump. No on-device visual/touch validation and no live provider network requests.
- THEME-003 adds pure-Dart ColorPalette/ColorPalettes with 20 built-in seed-color palettes (default purple), NexorCustomColors light/dark schemes, AppSettings customColorEnabled/customColorPaletteId, SettingsController setters, dynamic → custom → brand precedence, and SettingsPage Custom color switch and palette selector.
- Prior committed/pushed work includes THEME-002 (dynamic color + responsive theme selector; ADR-042), EDITOR-005, AI-001, AI-002, DOCUMENT-024, EDITOR-001, and earlier document features.
- Working tree is NOT clean: SCANNER-001 files, app/router wiring, tests, ADR-045, docs, state, and handoff are modified/new. No task is in progress; no follow-up task is authorized.

When the user gives a task, do this:
1. Restate the task ID, scope, and acceptance criteria in a short plan. Ask one focused question if the scope is unclear.
2. Mark the task in progress in agent-system/state/CURRENT_TASK.md.
3. Implement only that task with Clean Architecture and the existing code style.
4. Add unit/widget tests in test/ matching existing style.
5. Update relevant docs (docs/ARCHITECTURE.md, docs/ROADMAP.md, docs/SECURITY.md, docs/TECH_STACK.md, docs/DESIGN_SYSTEM.md, README.md). Update the ADR if an architectural decision changes.
6. Run the quality gates and report the real results:
   dart format --output=none --set-exit-if-changed .
   flutter analyze
   flutter test -r compact   (546 tests locally; 526 at pushed 24cde08)
   flutter build apk --debug (when UI or platform/Kotlin code changes)
7. Update agent-system/state/*, write agent-system/handoffs/<TASK-ID>.md, and refresh quick-start-prompt.md.
8. Commit and push only if the user explicitly authorized it for this task:
   git -c http.version=HTTP/1.1 push origin main
   Then verify with: git ls-remote origin refs/heads/main
9. Report: task ID, scope, files changed, summary, validation commands and results, docs updated, known limits, remaining work, and the next suggested task. Then STOP and wait for the user.

Suggested next tasks (not authorized): commit/push SCANNER-001; on-device validation of the Scanner page, Translator quick action, and Custom color settings; scanner follow-ups (camera gateway + permission, document capture, QR decoding, OCR, saving scans to the library); translator follow-ups; AI assistant execution; STORAGE-004 (document database adapter or SAF import/export); content-editor follow-ups.
````

## 1️⃣ Get the repo

```powershell
git clone https://github.com/minkhantthu2692-gif/NEXOR.git
cd NEXOR
git checkout main          # remote main has f88f420 (SCANNER-001 pushed); SCANNER-002 is local and not pushed yet
```

If continuing in the existing local workspace instead, keep the uncommitted SCANNER-002 changes and review `git status` first.

## 2️⃣ Install deps & run quality gates

```powershell
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze               # → "No issues found!"
flutter test -r compact       # → 552 tests pass locally with SCANNER-002 (546 at pushed f88f420)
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

- PROJECT_STATE.md – latest pushed commit `f88f420`; SCANNER-002 camera permission gateway (ADR-046) complete locally and uncommitted; 552 tests.
- CURRENT_TASK.md – no task in progress; SCANNER-002 complete locally but uncommitted.
- CURRENT_PHASE.md – Phase 10 scanner page foundation (`SCANNER-001`) and real camera permission states (`SCANNER-002`) complete; camera preview, capture, QR decoding, OCR, TTS, and browser integration remain.
- NEXT_ACTIONS.md – suggestions only: commit/push SCANNER-002, on-device validation, scanner follow-ups (camera preview/capture, QR decoding), translator follow-ups, AI assistant execution, `STORAGE-004`, or content-editor follow-ups.
- `agent-system/handoffs/SCANNER-002.md` + `docs/decisions/ADR-046-camera-permission-gateway-and-permission-handler-admission.md` – latest local change; `agent-system/handoffs/SCANNER-001.md` + `docs/decisions/ADR-045-scanner-page-foundation-and-camera-access-contract.md` – previous task.

## 4️⃣ (Optional) Start a new explicit task

The user must authorize ONE task (ID + short description), for example:

```text
Task ID: SCANNER-003
Description: Add camera preview and single-page document capture behind ScannerGateway.
```

Or explicitly authorize committing/pushing SCANNER-002 before starting anything else.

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
