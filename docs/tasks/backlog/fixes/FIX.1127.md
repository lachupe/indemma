---
id: "FIX.1127"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
review: {"reviewer": "fresh reviewer b6-small", "day": "2026-12-24", "sha": "fdd12a663a62", "verdict": "land", "check": ["test_verify_tickets.py"], "source": "storage/topics/bugfixing-1223/review-b6-small.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Bugfixing", "worker FIX.1127"]
stage: "handed-over"
branch: "fix/bugfixing-batch6-b-1224@9c6abc1de00a4f1160aa4babaf4b34dd613cb743"
worktree: "mume3d-bf-1127"
stage_note: "In the joint branch of five (1597 1616 1612 1127 1611), landing gate green 2026-12-24 on the rented machine, no bake needed."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1127", "branch": "fix/bugfixing-batch6-b-1224@9c6abc1de00a4f1160aa4babaf4b34dd613cb743", "started": "2026-12-24T10:34:41Z"}
---

# FIX.1127 — verify_tickets.rooms_of reads any bare number in a title as a room (PERF.53 'RTX 5060' -> #goto 5060)
## Goal and scope

`tools/verify_tickets.py:rooms_of` (the one reader of a ticket's rooms, fact `ticket.rooms`; the verifier and the status page's `#goto` chips use it) takes bare numbers from a ticket's title as room ids. A number that is not a room reference but happens to be a real room id becomes a false room: PERF.53's "RTX 5060" shows `#goto 5060` on the status page, and the verifier would judge room 5060 for it.

Fact and owner: `ticket.rooms`, `tools/verify_tickets.py:rooms_of`.

## Acceptance

- A bare 4-6 digit number in a title is a room when it is a room of the map and the grammar around it makes it no measure (a model name before it, a comparison, a count "N of", a coordinate, a unit after it), by one rule in `rooms_of`. The bare form stays a room because it is this project's usual way to name one (the lead, 2026-12-24, in place of "only where the title names it as one").
- Over all records no true room is lost against the old rule; every change is listed.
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

## Measured 2026-12-23 (Bugfixing)

Two tries, neither landed. (1) A rule that lists the words that may not stand beside a number (units, counted things): right on every title of today, but about 100 special words. (2) A rule by the title's shape only (room N, mume:N, parentheses, N:, beside a compass side or the map's own name): removes all 9 wrong rooms (FIX.165, 191, 305, 311, 745, 907, 1127, PERF.53, PERF.163) and loses 71 true rooms in 61 titles, because 'in 7829 stands' and 'within 1200 frames' have the same shape. A title cannot carry this fact. The cure at the source would be a rooms field in the record, written when the ticket is filed, with the title no longer read; that is a change of the record format, not of this function. Evidence: <storage>/topics/bugfixing-1223/FIX.1127-measured.md and 1127-first-try.patch.

## Independent review 2026-12-24 · fdd12a663a62 · fresh reviewer b6-small

- reviewer: fresh reviewer b6-small
- day: 2026-12-24
- sha: fdd12a663a62
- verdict: land
- check: test_verify_tickets.py
- source: storage/topics/bugfixing-1223/review-b6-small.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
