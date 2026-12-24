# Git Workflow

## Remote configuration

- Remote `origin`: `https://github.com/minkhantthu2692-gif/NEXOR.git`
- Default branch: `main`

Check with:

```bash
git remote -v
git status --short --branch
```

If `origin` is missing on a fresh clone/workspace:

```bash
git remote add origin https://github.com/minkhantthu2692-gif/NEXOR.git
```

## Commit and push authorization

A remote URL being configured does not grant permission to commit or push. The agent must only commit/push when the user explicitly asks for it for the current work.

Before commit:
- inspect `git status` and staged diff;
- ensure only task-scoped files are included;
- run relevant validation;
- scan for secrets and private files;
- use Conventional Commit format.

Never force-push, rewrite shared history, or push directly to a protected branch without explicit instruction.
