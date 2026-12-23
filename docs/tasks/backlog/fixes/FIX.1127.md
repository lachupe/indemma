---
id: "FIX.1127"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing"]
stage: "in-progress"
branch: "fix/1465-1466-1127-tickets-1223"
worktree: "mume3d-bf-tasks"
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-tasks", "branch": "fix/1465-1466-1127-tickets-1223", "started": "2026-12-23T16:17:49Z"}
---

# FIX.1127 — verify_tickets.rooms_of reads any bare number in a title as a room (PERF.53 'RTX 5060' -> #goto 5060)
## Goal and scope

`tools/verify_tickets.py:rooms_of` (the one reader of a ticket's rooms, fact `ticket.rooms`; the verifier and the status page's `#goto` chips use it) takes bare numbers from a ticket's title as room ids. A number that is not a room reference but happens to be a real room id becomes a false room: PERF.53's "RTX 5060" shows `#goto 5060` on the status page, and the verifier would judge room 5060 for it.

Fact and owner: `ticket.rooms`, `tools/verify_tickets.py:rooms_of`.

## Acceptance

- A title's number counts as a room only where the title names it as one (a room id in parentheses after a place, a `room N` / `mume:N` form, or the captured request's rooms), by one rule in `rooms_of`; model numbers, sizes, counts and times are not rooms.
- The verifier and the status page keep reading rooms through `rooms_of` only.

## Validation

Unit tests in tests/test_verify_tickets.py: "RTX 5060" gives no room, "(105752, 105754)" gives both; `tools/quick_gate.sh`.

## Decisions and evidence

Found 2026-12-12 by the status page follow-up (feat/status-page-goto), its worker's report: PERF.53 shows `#goto 5060`.

## Handoff / resume

Updated: 2026-12-12 Europe/Berlin
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing yet
Validation: none
Next action: decide the room-number rule in rooms_of
Blockers / unverified: none
