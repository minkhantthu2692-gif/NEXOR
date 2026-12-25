# NEXOR – Quick-Start Prompt (re-install / fresh agent)

## 1️⃣ Get the repo

```powershell
git clone https://github.com/minkhantthu2692-gif/NEXOR.git
cd NEXOR
git checkout main          # start from feature commit 560cbf7 (DOCUMENT-018 pushed)
```

## 2️⃣ Install deps & run quality gates

```powershell
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze               # → "No issues found!"
flutter test -r compact       # → 263 tests pass (4 new zoom/layout widget tests)
```

## 3️⃣ Verify the task state

```powershell
# Read the mandatory state files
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

- PROJECT_STATE.md – feature commit `560cbf7` on `origin/main`; `DOCUMENT-018` (viewer zoom/layout controls; ADR-032) completed; 263 tests.
- CURRENT_TASK.md – last completed task = `DOCUMENT-018`; no task authorized.
- NEXT_ACTIONS.md – "No tasks are currently authorized." (suggestions: `DOCUMENT-019`, `EDITOR-001`, `STORAGE-004`).
- `agent-system/handoffs/DOCUMENT-018.md` – full handoff for the last task.

## 4️⃣ (Optional) Start a new explicit task

The user must authorize ONE task (ID + short description), for example:

```text
Task ID: DOCUMENT-019
Description: Add annotations or notes to the document viewer.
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

1. Clone / pull to `main` (latest feature commit `560cbf7`).
2. Run `flutter pub get` → `dart format` → `flutter analyze` → `flutter test`.
3. Read the eight state files (see list above).
4. Either stop (one-task-at-a-time rule) or get an explicit task authorization and continue.
