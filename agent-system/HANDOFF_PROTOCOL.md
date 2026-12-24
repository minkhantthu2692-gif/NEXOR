# Handoff Protocol

A handoff must be understandable to a different agent after the previous agent has been uninstalled or its chat history lost. Store completed handoffs in `agent-system/handoffs/<TASK-ID>.md` using `agent-system/templates/HANDOFF_TEMPLATE.md`.

Include:
- task ID and final status;
- concise summary;
- files created/modified/deleted;
- important implementation decisions;
- commands actually run and results;
- tests added/changed;
- known limitations and blockers;
- docs and state files updated;
- remaining work within this task;
- suggested next task (suggestion only, not authorization).

Do not include API keys, personal document contents, private paths, or other secrets.

After writing the handoff and updating state, STOP. Do not implement the suggested next task.
