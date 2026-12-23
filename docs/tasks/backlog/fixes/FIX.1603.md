---
id: "FIX.1603"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Mapedits"
verification: {"test": "test_task_index.py, test_agent_skills.py and test_agent_types.py pass"}
topic_plan: "self"
fast_check: "test_task_index: a looked-into ticket never falls back to open"
deep_check: "A fresh worker reads only the skill and leaves seven sample tickets in the right state"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits"]
stage: "in-progress"
branch: "feat/take-ticket-skill"
worktree: "mume3d-take-ticket"
assignment: {"session": "920c6d17-8ad0-4929-8bcc-6df922eaad44", "name": "Mapedits", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-take-ticket", "branch": "feat/take-ticket-skill", "started": "2026-12-23T20:18:37Z"}
---

# FIX.1603 — A ticket somebody worked on still says open: one skill takes it, tags it and leaves it in its true state
## Goal and scope

Request: the user, 2026-12-23: "If you processed them, then they are all at least being worked on and not anymore in open state." and
"How comes this wasn't done? We should have a skill which picks and assigns the ticket to you, the same skill should moe the ticket, put you tag and worktree on the ticket etc"
Outcome: one skill (indemma-take-ticket) picks a ticket, claims it with session, branch and worktree, and leaves it in the state it is really in; the tool refuses the way back to plain open without a reason.
Cause: 193 map-edit tickets were worked on that day and 192 still said open: a brief told sessions to `release` a ticket they brought no commit for, and bulk checks wrote only to report files.
Constraints: ADR 0507 (skills stay hidden from the starting list; AGENTS.md and the worker card name this one), ADR 0519.

## Acceptance

- `pickup --next --kind=mapedit` picks the first free ticket and claims it with session, branch and worktree.
- `outcome ID met|waits|ask --why=TEXT` leaves a ticket at needs-verification, blocked or needs-decision, never open.
- `release ID` without `--why` is refused and names `outcome`.
- A fresh worker that reads only the skill leaves every sample ticket in the right state.

## Validation

test_task_index.py, test_agent_skills.py, test_agent_types.py
