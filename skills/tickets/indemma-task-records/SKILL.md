---
name: indemma-task-records
disable-model-invocation: true
description: >-
  Create, find, update and stage Indemma tickets (FEAT, FIX, MAPEDIT, PERF records in docs/tasks/backlog,
  task_index.py, pipeline stages, the user's acceptance page) and record the user's decisions as ADRs. Use for "make a
  ticket", "file this", "what is the status of FIX.123", "find the ticket about X", "record this decision", an ADR
  number, moving a ticket's stage, or accept.py.
---

# Task records

Runs: this session ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

Commands and traps: docs/manual/landing.md, "Task records"; the tracker: docs/agents/issue-tracker.md; stages: docs/manual/landing.md "Coordinator rules and lessons" and docs/tasks/pipeline.md.

1. `python3 tools/task_index.py show ID`, `find "words"`, `list --kind=mapedit --priority=P0`. Never load the whole backlog.
2. New: `python3 tools/task_index.py new --kind=feature|fix|mapedit|perf --title="..."` reserves the number on origin (offline: `--provisional`, then `assign` before landing). Write the user's words, the rooms, what done looks like. Words that ask for a model: indemma-request-model adds its row, linked both ways.
3. Edit a record's metadata, then `rebuild` and `check`. Never edit `TODO.md` or an index; a branch need not commit `TODO.md`.
4. Follow [evidence and closure](../../../docs/agents/issue-tracker.md#evidence-and-closure).
   For a new ticket follow [indemma-refine](../indemma-refine/SKILL.md) and record its route.
   At pickup or handover, record the active session with `stage ID fixing`, then `stage ID gate --branch=BRANCH` before the final commit.
   For tools-only proof, the landing writes `prove_by` when needed. New work needs [indemma-review](../indemma-review/SKILL.md) before closure (ADR 0371).
   Visual work waits for a verifier and the user's acceptance. Only an explicit dated instruction permits
   `stage ID ask-user --why="..."` for a landed ticket (ADR 0294).
5. A user decision that changes how something is built or judged: an ADR in docs/adr (INDEX.md, "How to add an ADR") in the same landing; its number from `python3 tools/adr_index.py reserve "Title"` (one shared counter; the gate refuses a number taken twice).
6. Follow the workflow for delegated design calls. When Fable decides, record "decided by Fable, DATE" in the ticket.
7. Use the board Acceptance tab or a standalone round for selected IDs (indemma-acceptance).
   The coordinator runs `python3 tools/accept.py apply RESULTS.json` on a branch.
8. For a required decision run `python3 tools/task_index.py block ID --question="..."`. A single sentence or
   question bullets under `## Question for the user` appear in the acceptance tool. Add optional
   `Pictures: <storage>/...png`. Keep the answer under `## Answer DATE`.
9. The board reads records from origin/main. Branch events can appear sooner. Hand a records-only branch over at once (records and docs land without tests, `land.sh --no-tests`), never with the code days later (2026-12-12: PERF.102-109 sat on a plan branch and the board could not show them).
10. A ticket of a goal or track goes into that row's Tickets column in [docs/plan/goals.md](../../../docs/plan/goals.md) in the same commit; the board's Tracks and topics tab lists a track's tickets from that column.
11. Once the user answers a blocked ticket, `unblock ID` and give it a builder in the same step; an answered question left at `blocked_on: user` stays on the user's page (FEAT.483, answered 2026-12-03, still waiting there 2026-12-12).
