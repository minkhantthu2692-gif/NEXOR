# NEXOR – Quick-Start Prompt (re-install / fresh agent)

## 0️⃣ Copy-paste prompt for a new AI agent

Copy the whole block below into a new agent session. It is safe to use as-is.

````text
Continue the NEXOR repository from its current state.

Repository: https://github.com/minkhantthu2692-gif/NEXOR.git (branch main)
Latest feature commit on origin/main: d24f368 (feat: add free text-selection highlights in the viewer (DOCUMENT-024; ADR-039))
Previous feature commits: aa4867f (EDITOR-001; ADR-038), 5c5acd6 (DOCUMENT-023; ADR-037), a287fcc (DOCUMENT-022; ADR-036), d2d4384 (DOCUMENT-021; ADR-035), 9b7f651 (DOCUMENT-020; ADR-034), 0431ca4 (DOCUMENT-019; ADR-033), and 560cbf7 (DOCUMENT-018; ADR-032).
The DOCUMENT-024 state/handoff follow-up commit is pushed to origin/main as well. The working tree should be clean.

Before doing anything:
1. Read AGENTS.md, then agent-system/BOOTSTRAP.md, agent-system/WORKFLOW.md, and agent-system/TASK_PROTOCOL.md.
2. Read all files in agent-system/state/ (PROJECT_STATE.md, CURRENT_TASK.md, CURRENT_PHASE.md, ACTIVE_TASKS.md, BLOCKERS.md, NEXT_ACTIONS.md).
3. Read agent-system/handoffs/DOCUMENT-024.md and docs/decisions/ADR-039-free-text-selection-highlights.md. Read older handoffs/ADRs (for example EDITOR-001.md and ADR-038) if needed.
4. Run git status --short --branch and git log --oneline -5 to confirm the code matches the state.

Hard rules:
- No task is currently authorized. Do not start any task on your own.
- Do not commit or push unless the user explicitly authorizes it for the current task.
- Implement ONE task only, and only after the user gives its task ID and a short description.
- If the user has not given a task yet, ask for exactly one task ID and description, then stop.
- Do not add dependencies without recorded approval in docs/TECH_STACK.md.
- Use Material 3 only. Keep data local. No secrets in code, logs, tests, or git.
- Do not claim a check passed unless you ran it and saw the result.

Current state:
- DOCUMENT-024 (free text-selection highlights in the viewer; ADR-039) is complete, committed as d24f368, and pushed to origin/main. Adds per-paragraph SelectionArea/SelectionListener, whitespace-trimmed/clamped range normalization, and a selection-toolbar Highlight selection/Remove selection highlight action reusing the existing highlight editor/repository.
- EDITOR-001 (paragraph text and alignment editing; ADR-038) is complete, committed as aa4867f, and pushed to origin/main. Adds ParagraphAlignment enum (start/center/end) on ParagraphBlock, schemaVersion 2 codec with v1 read path, DocumentContentEditor use case, DocumentEditorPage, viewer edit action + alignment rendering.
- DOCUMENT-023 (saved text-range highlights in the viewer; ADR-037) is complete, committed as 5c5acd6, and pushed.
- DOCUMENT-022 (whole-paragraph highlights in the viewer; ADR-036) is complete, committed as a287fcc, and pushed.
- DOCUMENT-021 (multiple notes per paragraph; ADR-035) is complete, committed as d2d4384, and pushed.
- DOCUMENT-020 (notes overview in the viewer; ADR-034) is complete, committed as 9b7f651, and pushed.
- 377 tests pass (4 new DOCUMENT-024 tests added to the 373 prior; 75 tests in document_library_page_test.dart). flutter analyze reports no issues. dart format reports no changes (95 files).
- Last debug arm64 APK build passed (100,770,414 bytes). No on-device runtime validation yet.
- No task is in progress. No task is authorized. Working tree should be clean.

When the user gives a task, do this:
1. Restate the task ID, scope, and acceptance criteria in a short plan. Ask one focused question if the scope is unclear.
2. Mark the task in progress in agent-system/state/CURRENT_TASK.md.
3. Implement only that task with Clean Architecture and the existing code style.
4. Add unit/widget tests in test/ that match the existing test style (see test/features/documents/presentation/document_library_page_test.dart and test/app/app_routing_test.dart).
5. Update the relevant docs (docs/ARCHITECTURE.md, docs/ROADMAP.md, docs/SECURITY.md, docs/TECH_STACK.md, README.md). Add a new ADR if an architectural decision changes.
6. Run the quality gates and report the real results:
   dart format --output=none --set-exit-if-changed .
   flutter analyze
   flutter test -r compact   (currently 377 tests)
   flutter build apk --debug --target-platform android-arm64 (when UI or platform code changes)
7. Update agent-system/state/*, write agent-system/handoffs/<TASK-ID>.md, and refresh quick-start-prompt.md.
8. Commit and push only if the user explicitly authorized it for this task:
   git -c http.version=HTTP/1.1 push origin main
   Then verify with: git ls-remote origin refs/heads/main
9. Report: task ID, scope, files changed, summary, validation commands and results, docs updated, known limits, remaining work, and the next suggested task. Then STOP and wait for the user.

Suggested next tasks (not authorized): STORAGE-004 (document database adapter or SAF import/export), a new content-editing feature beyond paragraph text and alignment, or on-device viewer/editor validation when an Android device/emulator is available.
````

## 1️⃣ Get the repo

```powershell
git clone https://github.com/minkhantthu2692-gif/NEXOR.git
cd NEXOR
git checkout main          # remote main has the DOCUMENT-024 feature commit d24f368 and its state/handoff follow-up
```

## 2️⃣ Install deps & run quality gates

```powershell
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze               # → "No issues found!"
flutter test -r compact       # → 377 tests pass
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

- PROJECT_STATE.md – feature commit `d24f368` on `origin/main`; `DOCUMENT-024` (free text-selection highlights; ADR-039) completed and pushed; 377 tests.
- CURRENT_TASK.md – last completed task = `DOCUMENT-024`; no task authorized.
- NEXT_ACTIONS.md – suggestions only: `STORAGE-004`, a new content-editing feature, and on-device validation.
- `agent-system/handoffs/DOCUMENT-024.md` – full handoff for the last task.

## 4️⃣ (Optional) Start a new explicit task

The user must authorize ONE task (ID + short description), for example:

```text
Task ID: STORAGE-004
Description: Add a document database adapter or SAF import/export.
```

Then follow `AGENTS.md` and `agent-system/WORKFLOW.md`:

1. Confirm the task ID/scope/acceptance criteria in `agent-system/state/CURRENT_TASK.md`.
2. Implement only that task (Clean Architecture, Material 3 only, no unapproved dependencies).
3. Add tests in `test/` (match the style of `test/features/documents/presentation/document_library_page_test.dart` and `test/app/app_routing_test.dart`).
4. Update the relevant docs (`docs/ARCHITECTURE.md`, `docs/ROADMAP.md`, `docs/SECURITY.md`, `docs/TECH_STACK.md`, `README.md`, and a new ADR if an architectural decision changes).
5. Run the quality gates (`dart format`, `flutter analyze`, `flutter test`).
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

1. Clone / pull to `main` (latest feature commit `d24f368`).
2. Run `flutter pub get` → `dart format` → `flutter analyze` → `flutter test` (377 tests).
3. Read the state files (see list above) and `agent-system/handoffs/DOCUMENT-024.md`.
4. Either stop (one-task-at-a-time rule) or get an explicit task authorization and continue.
