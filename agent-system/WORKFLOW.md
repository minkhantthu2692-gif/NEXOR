# Agent Workflow

## One-task execution loop

Understand → inspect → plan → implement one task → validate → document → update state → handoff → STOP.

## Planning

For the authorized task, identify:
- objective and user value;
- exact in-scope behavior;
- explicit non-goals;
- dependencies;
- files/modules likely affected;
- acceptance criteria;
- tests and validation;
- documentation/state updates.

Do not turn a feature request into permission to implement the entire feature family. For example, a request for text alignment does not authorize font family, font size, text color, or paragraph spacing.

## Scope changes

If a necessary change falls outside scope:
1. stop before implementing it;
2. describe why it is necessary;
3. list the smallest proposed scope adjustment;
4. ask the user for approval.

Bug fixes directly required to make the authorized task work may be included if they remain tightly scoped and are documented.

## Finish

Run only relevant validation plus baseline checks when practical. Update docs and state. Provide a concise report. Do not begin the next task.
