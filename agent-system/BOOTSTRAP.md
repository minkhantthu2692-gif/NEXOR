# Agent Bootstrap

This file is the portable onboarding procedure for a fresh or reinstalled coding agent.

1. Read repository `AGENTS.md`.
2. Read `agent-system/WORKFLOW.md` and `TASK_PROTOCOL.md`.
3. Read all current state files in `agent-system/state/`.
4. Run `git status --short --branch` and inspect recent commits.
5. Inspect the actual code for the area relevant to the user's latest task.
6. Determine whether the user has authorized a specific task in the latest instruction.
7. If not authorized, do not code. Summarize current state and ask what single task to perform.
8. If authorized, confirm task ID/scope/acceptance criteria. If unclear, ask one focused clarification before implementation.
9. Implement only that task.
10. Validate, document, update state, write handoff, then stop.

Never rely on local agent memory, plugin state, chat history, or a previous agent installation. The repository is the portable project memory.
