---
name: indemma-goals
description: >-
  Check the current Indemma goals and their progress, measured from tickets and landings, and update their State and Next
  columns. Use for "what are the goals", "how far is X", "progress", "are we on track", "what is the focus", or before
  choosing what to work on next.
---

# Goals

Runs: this session (the session's model) ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

The list: docs/plan/goals.md. Only the user adds, drops or reorders a goal; you update State and Next.
1. For each goal row, measure, never from memory: its tickets (`tools/task_index.py show ID`, stage and status), what
   landed since the last update (`git log origin/main --since=... --format=%s | grep ID`), what waits for the user
   (docs/tasks/review/REVIEW-LIST.md, `tools/accept.py` stage `user`).
2. State: one line, what the player sees now and the numbers that move (closed of total, rooms left). Say plainly when a
   number did not move since the last update.
3. Next: the one action that moves the goal, and who owns it.
4. A goal whose "Done looks like" holds: propose to the user to close it, with the evidence; never close it yourself.
5. Answer the user in game terms (skill indemma-report's format when they ask for a report). Commit the updated file on a docs
   branch and hand it over (text only, `land.sh --no-tests`).
