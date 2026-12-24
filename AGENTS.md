# Agent Instructions — NEXOR

This file is the repository-wide entry point for every coding agent.

## Mandatory bootstrap

Before changing anything:

1. Read `agent-system/BOOTSTRAP.md`.
2. Read `agent-system/WORKFLOW.md`.
3. Read `agent-system/state/PROJECT_STATE.md`, `CURRENT_PHASE.md`, `CURRENT_TASK.md`, `ACTIVE_TASKS.md`, `BLOCKERS.md`, and `NEXT_ACTIONS.md`.
4. Read the relevant architecture, design, security, and feature specifications.
5. Inspect the actual repository and git status. Do not assume documentation perfectly reflects code.
6. Identify the single task explicitly authorized by the user's latest instruction.

If no implementation task is explicitly authorized, do not implement a feature. You may explain findings and propose a task for approval.

## Hard stop / task boundary

- Implement ONE explicitly authorized task only.
- Do not automatically continue to the next task, even if it is listed in a roadmap or task queue.
- Do not bundle adjacent features for convenience.
- Do not perform unrelated refactoring.
- If the task requires an out-of-scope prerequisite, stop and report the blocker. Ask for authorization before expanding scope.
- After implementation, run applicable validation, update relevant docs and state files, write a handoff report, and STOP.
- Do not commit or push unless the user explicitly authorizes the commit/push for the current task. A configured remote is not permission to publish.

## Product constraints

- Target: Android, Flutter/Dart, with Kotlin platform integration only where justified.
- UI: Google Material 3 / Material Expressive design language exclusively. Do not mix Cupertino, web-style, glassmorphism, neumorphism, or unrelated design systems.
- Reference screenshots are conceptual references, not pixel-perfect requirements. Improve layout, labels, hierarchy, spacing, contextual actions, More menus, and accessibility when useful while preserving the Material design language.
- Initial data architecture is local-only. Keep clean storage interfaces so future cloud adapters could be added, but do not implement Firebase, Supabase, sync, or remote user-data storage unless explicitly authorized.
- AI is optional BYOK. Core document workflows must remain useful without AI and without network access.
- Never hardcode provider model catalogs. Discover models from provider APIs where supported and represent unsupported discovery honestly.
- Keep secrets out of source, logs, tests, screenshots, and git.
- Preserve user data and original imported files. Prefer non-destructive transformations and versioned working copies.

## Engineering quality

- Follow feature-first Clean Architecture and dependency inversion.
- Keep domain logic independent of Flutter widgets and platform APIs.
- Use explicit interfaces/contracts for engines and adapters.
- Add tests for behavior changed by the task.
- Run formatter, analyzer, and relevant tests.
- Do not claim a command passed unless it was actually run.
- Update architecture decision records when changing an accepted architectural decision.
- Keep `agent-system/state/*` accurate.

## Completion response

Report: task ID, scope, files changed, implementation summary, validation commands/results, documentation updated, known limitations, remaining work, and exact next suggested task. Then STOP and wait for the user.
