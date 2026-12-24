# OpenCode project notes

OpenCode-specific configuration is intentionally minimal. Canonical instructions live in root `AGENTS.md` and `agent-system/`.

If adding OpenCode rules or commands, keep them as thin adapters that reference the canonical project rules. Do not put unique project state only in OpenCode's local storage.
