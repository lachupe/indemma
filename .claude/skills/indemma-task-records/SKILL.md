---
name: indemma-task-records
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
2. New: `python3 tools/task_index.py new --kind=feature|fix|mapedit --title="..."` reserves the number on origin (offline: `--provisional`, then `assign` before landing). Write the user's words, the rooms, what done looks like. Words that ask for a model: indemma-request-model adds its row, linked both ways.
3. Edit a record's metadata, then `rebuild` and `check`. Never edit `TODO.md` or an index; a branch need not commit `TODO.md`.
4. Status: `set ID needs-verification` for done but unseen, never `done` (the user's OK sets done). Stage: `stage ID... fixing|gate` (workers); package and baking are the coordinator's; the landing sets shots (with `landed:`, from a `Fixes:` trailer), `verify_tickets.py apply` (pictures) or `verify_tickets.py prove` (its named tests green on main; never a map edit) sets user; set_stage refuses those without that evidence and refuses a sweep's note (FIX.791). Only on the user's own word, a landed ticket no picture can judge (sound, performance, feel): `stage ID... ask-user --why="<the user's decision, with its day>" [--question="..."]` writes the sealed `asked_user:` and sets user; the page shows it without pictures (ADR 0294). Never hand-write `asked_user:`; check rejects it.
5. A user decision that changes how something is built or judged: an ADR in docs/adr (INDEX.md, "How to add an ADR") in the same landing; its number from `python3 tools/adr_index.py reserve "Title"` (one shared counter; the gate refuses a number taken twice).
6. A design call that would stop a ticket: ask a Fable adviser; record "decided by Fable, DATE" in the ticket.
7. `python3 tools/accept.py [IDS]` is the user's Done/Broken/Skip page (stage `user` only); `accept.py apply RESULTS.json` on a branch.
8. A ticket you cannot do without the user waits as a state, never as a "not done, needs the user" outcome line: `python3 tools/task_index.py block ID --question="..."` (sets `blocked_on: user`, clears the stage, writes the question; no stage and no `done` while it stands, FIX.791 step 7), `unblock ID` once answered. A newer ticket that carries the same ask closes the old one as superseded (`task_index.supersede()`, `superseded_by:`), never as done. A question only the user can answer goes under a `## Question for the user` heading in its record: one sentence, or one bullet per question (text before the bullets is context), an optional `Pictures: <storage>/...png` line. accept.py lists every open one in its questions section (`accept.py --questions` for those alone; the user, 2026-12-01: "Preferably add a questions section to acceptance app"); `apply` writes the answer under `## Answer DATE` and takes the question out of the section. A decided record with no change: the answer under `## Answer`, status `done`, owner `unassigned`.
9. The status board and every other session read records from `main` only: a new or changed record is invisible until it lands. Hand a records-only branch over at once (records and docs land without tests, `land.sh --no-tests`), never with the code days later (2026-12-12: PERF.102-109 sat on a plan branch and the board could not show them).
10. A ticket of a goal or track goes into that row's Tickets column in [docs/plan/goals.md](../../../docs/plan/goals.md) in the same commit; the board's Tracks and topics tab lists a track's tickets from that column.
11. Once the user answers a blocked ticket, `unblock ID` and give it a builder in the same step; an answered question left at `blocked_on: user` stays on the user's page (FEAT.483, answered 2026-12-03, still waiting there 2026-12-12).
