---
name: indemma-task-records
disable-model-invocation: true
description: >-
  Create, find, update and stage Indemma tickets (FEAT, FIX, MAPEDIT, PERF, BAKE records in docs/tasks/backlog,
  task_index.py, pipeline stages, the user's acceptance page) and record the user's decisions as ADRs. Use for "make a
  ticket", "file this", "what is the status of FIX.123", "find the ticket about X", "record this decision", an ADR
  number, moving a ticket's stage, or accept.py.
---

# Task records

Runs: this session ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

Commands and traps: docs/manual/landing.md, "Task records"; the tracker: docs/agents/issue-tracker.md; stages: docs/manual/landing.md "Coordinator rules and lessons" and docs/tasks/pipeline.md.

For a track, link the agreed outcome at pickup. The topic lead runs the
[track check](../../session/indemma-track-check/SKILL.md) after landing or review to reconcile evidence,
move records and choose the next ready step.

All work with tickets goes through this skill (and the other ticket skills) and underneath them through scripts
(`tools/task_index.py`, `tools/ticket_review.py`, `tools/verify_tickets.py`, `tools/accept.py`, `tools/finds.py`,
`tools/status.py`). Never hand-edit ticket frontmatter or stage fields.

1. `python3 tools/task_index.py show ID`, `find "words"`, `list --kind=mapedit --priority=P0`. Never load the whole backlog.
2. New: `python3 tools/task_index.py new --kind=feature|fix|mapedit|perf|bake --title="..."` reserves the number on origin (offline it refuses) and publishes the record on the records branch at once. `bake` is only for how the bake runs: speed, what it makes again, steps, checks, faults (ADR 0522). Write the user's words, the rooms, what done looks like. Words that ask for a model: indemma-request-model adds its row, linked both ways.
3. Records (docs/tasks, docs/adr, docs/plan, docs/decisions) live on the records branch `ledger`, never on a branch for main (ADR 0400). Every ticket script publishes its change at once:
   - Pickup (work starts): `python3 tools/task_index.py pickup ID [--branch=BRANCH] [--worktree=NAME] [--name="Session"] [--note="..."]` sets `stage: in-progress`, records session ID, session name, worktree basename and branch, and sets `owner` to the picking-up session.
   - Handover (finished, gated, ready for coordinator): `python3 tools/task_index.py handover ID [--branch=BRANCH[@SHA]] [--note="..."]` sets `stage: handed-over` with the same assignment metadata.
   - Outcome (looked into, no commit of yours): `outcome ID met|waits|ask --why="..."`. Release (never started): `release ID --why="..."`, back to open.
   Taking a ticket and leaving it, step by step: [indemma-take-ticket](../indemma-take-ticket/SKILL.md).
   - Status, priority, supersede, note: `set ID STATUS`, `set ID --priority=PN`, `supersede ID --by=OTHER --why="..."`, `note ID [--heading=TITLE] "TEXT"`.
   - Another kind: `rename ID [ID...] --kind=KIND --dry-run`, read what would change, then without `--dry-run`. The old id keeps finding the ticket; never move a record by hand.
   After a prose body edit run `check`, then `python3 tools/records.py commit -m "what" PATH...`; it pushes in seconds, whatever lands or bakes. Never edit `TODO.md` or an index.
4. Follow [evidence and closure](../../../docs/agents/issue-tracker.md#evidence-and-closure).
   For a new ticket follow [indemma-refine](../indemma-refine/SKILL.md) and record its route.
   At pickup call `python3 tools/task_index.py pickup ID` (`in-progress`); before the final commit and `PLEASE LAND` call
   `python3 tools/task_index.py handover ID` (`handed-over`). Legacy aliases `stage ID fixing` and `stage ID gate`
   route through the same check and are deprecated.
   For tools-only proof, the landing writes `prove_by` when needed. Every ticket needs one [indemma-review](../indemma-review/SKILL.md) before it lands, and `set ID done` is refused with what is missing (ADR 0521).
   A ticket whose request stores a camera waits for a verifier. Link the request it comes from with `--request=ID` on `new` or `set`. `close ID` records the user's own words, never yours. Only an explicit dated instruction permits
   `stage ID ask-user --why="..."` for a landed ticket (ADR 0294).
5. A user decision that changes how something is built or judged: an ADR in docs/adr (INDEX.md, "How to add an ADR"), published with `tools/records.py commit` beside the code's hand-over; its number from `python3 tools/adr_index.py reserve "Title"` (one shared counter; the gate refuses a number taken twice).
6. Follow the workflow for delegated design calls. When Fable decides, record "decided by Fable, DATE" in the ticket.
7. Use the board Acceptance tab or a standalone round for selected IDs (indemma-acceptance).
   The coordinator runs `python3 tools/accept.py apply RESULTS.json`; it writes on the records branch at once.
8. For a required decision run `python3 tools/task_index.py block ID --question="..."`. A single sentence or
   question bullets under `## Question for the user` appear in the acceptance tool. Add optional
   `Pictures: <storage>/...png`. Keep the answer under `## Answer DATE`.
9. The board reads records from the records branch (each checkout syncs its copy at most every minute; `tools/records.py sync` at once). A code commit names the ticket it closes with a `Fixes: ID` trailer; the landing writes that ticket's stage on the records branch. Never put records on a code branch (the hand-over check refuses it).
10. A ticket of a goal or track goes into that row's Tickets column in [docs/plan/goals.md](../../../docs/plan/goals.md), published in the same `records.py commit`; the board's Tracks and topics tab lists a track's tickets from that column.
11. Once the user answers a blocked ticket, `unblock ID` and give it a builder in the same step; an answered question left at `blocked_on: user` stays on the user's page (FEAT.483, answered 2026-12-03, still waiting there 2026-12-12).
