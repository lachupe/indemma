---
name: indemma-goals
disable-model-invocation: true
description: >-
  Check the current Indemma goals and their progress, measured from tickets and landings, and update their State and Next
  columns. Use for "what are the goals", "how far is X", "progress", "are we on track", "what is the focus", or before
  choosing what to work on next.
---

# Goals

Runs: this session (the session's model) ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

Run the [track check](../indemma-track-check/SKILL.md) when choosing the next step. Link the
current outcome in the ledger plan. Keep pending evidence distinct from the last landed revision.

The list: docs/plan/goals.md. Only the user adds, drops or reorders a goal; you update State and Next.
1. Measure the relevant row on origin/main. Use `tools/status.py board` for stages and user decisions.
   Check the record's `landed` or `proven` evidence. A log mention alone proves nothing.
2. State: one line, what the player sees now and the numbers that move (closed of total, rooms left). Say plainly when a
   number did not move since the last update.
3. Next: the one action that moves the goal, and who owns it.
4. A goal whose "Done looks like" holds: propose to the user to close it, with the evidence; never close it yourself.
5. Answer the user in game terms (skill indemma-report's format when they ask for a report). Publish the updated file at once:
   `python3 tools/records.py commit -m "goals: ..." docs/plan/goals.md` (the records branch, ADR 0400).
