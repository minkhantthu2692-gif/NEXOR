# Task Protocol

## Task sizing

Prefer one independently testable behavior per task. A task may include the minimal UI, domain, persistence, and tests required for that one behavior. Split unrelated controls into separate tasks.

Examples:
- `EDITOR-001`: paragraph alignment only.
- `EDITOR-002`: font family selection only.
- `EDITOR-003`: font size control only.
- `EDITOR-004`: text color only.
- `TRANSLATOR-001`: source-language auto-detection only.
- `TRANSLATOR-002`: manual source-language selection only.
- `TRANSLATOR-003`: target-language selection only.

## Required task fields

- ID and title
- Status
- Objective
- Scope
- Non-goals
- Dependencies
- Acceptance criteria
- Test plan
- Documentation impact
- Completion report

## Status values

`proposed`, `ready`, `in_progress`, `blocked`, `completed`, `cancelled`.

Do not change a task to `in_progress` unless the user has authorized it. Do not mark complete without validation evidence.
