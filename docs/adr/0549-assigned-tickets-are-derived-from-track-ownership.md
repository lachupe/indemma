# 0549 — Assigned tickets are derived from track ownership
Status: accepted
Date: 2026-12-24   Decided by: the user
Tags: process, tickets, tooling

## Evidence
The user, 2026-12-24: "Add new category \"assigned\" to the tickets. If ticket has a track it is assigned to, it moves to
assigned category. Adapt the board. Go over all tickets, if they are assigned, set the state."

## Context
Tickets record ownership in their `owner`, `assignment` and goals/bake-track listings; a track is a line of work or topic
session. Records on the shared ledger are read by checkouts running older tools, and old `tools/task_index.py` rejects an
unknown `status` when loading records. A new stored status would therefore break those checkouts before this branch lands.

## Decision
`assigned` is a derived ticket category, not a stored status. A record whose stored status is `open`, which has no pipeline
stage, and which has a track is shown, filtered and counted as `assigned`. The track is the optional `track` field, else the
first track row of `docs/plan/goals.md` or `docs/plan/bake-track.md` naming the ticket, else the assignment name or session,
else the owner when it is not `unassigned`. `tools/task_index.py assign ID [ID...] --track="NAME"` writes the optional
`track` field (and `--clear` removes it); old checkouts ignore that field. `task_index.py set ID assigned` is refused.
Done and superseded records stay done or superseded; `blocked`, `needs-decision`, `needs-verification`, `needs-review` and
`parked` keep their status; a stage keeps its stage column. The board adds an Assigned column and a track-grouped Assigned
tickets list and shows the track on the ticket views.

## Why
The user asked for the category and for the board to show which track holds each ticket. Deriving it keeps the shared
records readable by old checkouts and leaves `status` as the record's remaining-work field.

## Consequences
Old checkouts continue to read every record; they do not show the assigned category until they update. `track` is optional
and only the ticket tool writes it. The tracked ticket counts follow the records and goals/bake-track listings; no ticket
list is copied into code or tests.

## Sources
The user request of 2026-12-24; tools/task_index.py, tools/status_board.py, tools/status_page.py,
docs/agents/issue-tracker.md, docs/manual/status-board.md.
