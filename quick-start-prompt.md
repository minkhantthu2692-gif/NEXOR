# NEXOR – Quick‑Start Prompt (re‑install / fresh OpenCode)

## 1️⃣ Get the repo
```powershell
git clone https://github.com/minkhantthu2692-gif/NEXOR.git
cd NEXOR
git checkout main          # → origin/main is at ca815b4 (DOCUMENT‑016 docs follow-up push)
```
2️⃣ Install deps & run quality gates
```powershell
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze               # → “No issues found!”
flutter test -r compact       # → 248 tests pass (38 page widget tests)
```
3️⃣ Verify the task state
```powershell
# Read the four mandatory state files (OpenCode expects them)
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
- PROJECT_STATE.md – 248 tests, 164 docs‑related, head at ca815b4 (DOCUMENT‑016 docs follow-up committed & pushed; implementation at ad421f0).
- CURRENT_TASK.md – last completed task = DOCUMENT‑016; no task in progress.
- NEXT_ACTIONS.md – “No tasks are currently authorized.”

4️⃣ (Optional) Start a new explicit task
If you want to begin another feature (e.g. DOCUMENT‑017):
1. Edit agent-system\state\CURRENT_TASK.md – set the new task_id and description.
2. Edit agent-system\state\NEXT_ACTIONS.md – add a new numbered suggestion.
3. Re‑run the three quality‑gate commands above to confirm the suite still passes.

5️⃣ Handy one‑liners
```powershell
# Show current task / phase
(gc agent-system\state\CURRENT_TASK.md).Trim()
(gc agent-system\state\CURRENT_PHASE.md).Trim()

# List uncommitted changes
git status --short

# Re‑run tests after any edit
flutter test -r compact
```
6️⃣ Bottom line
1. Clone / pull to main at ca815b4 (DOCUMENT‑016 docs follow-up push; implementation at ad421f0).
2. Run flutter pub get → dart format → flutter analyze → flutter test.
3. Read the eight state files (see list above).
4. Either stop (per the one‑task‑at‑a‑time rule) or authorise a new task and continue.
Save this markdown as quick-start-prompt.md and you’ll have a reproducible bootstrap for any fresh OpenCode installation or a different AI agent.
