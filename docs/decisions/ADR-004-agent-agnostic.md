# ADR-004: Agent-agnostic repository memory and strict task authorization

- Status: Accepted
- Decision: Repository documentation and state files are the source of truth across agents. Every user prompt authorizes only its stated task. After completion, validation, documentation, and handoff, the agent must stop.
- Rationale: The user frequently changes/reinstalls coding tools and wants to avoid duplicated work and wasted free AI usage.
- Consequence: Maintain portable instructions, state files, task templates, and handoff reports. Agent-specific configuration is only an adapter.
