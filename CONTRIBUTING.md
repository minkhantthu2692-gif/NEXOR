# Contributing

## Change policy

All work is task-scoped and user-authorized. Read `AGENTS.md` and `agent-system/WORKFLOW.md`.

## Code conventions

- Dart formatting: `dart format .`
- Static analysis: `flutter analyze`
- Tests: `flutter test`
- Prefer small, cohesive changes.
- Use descriptive names and document non-obvious decisions.
- Keep presentation, application, domain, and infrastructure responsibilities separated.
- Do not add a dependency without checking maintenance, license, Android compatibility, offline behavior, and alternatives.

## Commit convention

Use Conventional Commits, for example:

- `feat(editor): add paragraph alignment`
- `fix(reader): restore page position`
- `docs(agent): clarify handoff protocol`
- `test(ocr): cover page checkpoint recovery`

One authorized task should normally map to one focused commit. Do not commit or push without explicit user authorization.
