---
id: "FIX.683"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.683 — verify_tickets room picker reads a file:line number as a room (FIX.317 'world_terrain.gdshader:646' -> room 646)
## Goal and scope

`tools/verify_tickets.py` `rooms_of()` takes room numbers from a record's title with
`(?<![\w.#/-])(\d{3,6})\b` and keeps any that is a room of the map (`accept.is_room`). A `file:line` reference is not
excluded: FIX.317's title "world_terrain.gdshader:646" gave room 646 (a real room, a small dark cave), so the shots
job of 2026-11-28 (shots-1128a) photographed the wrong place and the verifier had nothing to judge. Owned path:
`tools/verify_tickets.py` (and `accept.rooms_in_text` if it shares the hole).

## Acceptance

- A number right after `:` that follows a file name (`name.ext:NNN`, also `:NNN:MM`) is never read as a room, in the
  title and in the prose picker alike: one rule for both pickers, not a FIX.317 exception.
- A unit test with such a title and a real room in the same title picks only the room.

## Validation

`python3 -m pytest` on the verify_tickets tests; `tools/quick_gate.sh`; then `verify_tickets.py capture --plan-only FIX.317`
plans no view of room 646.

## Decisions and evidence

Found by the laptop's shots-1128a verifier (FIX.317 pictures of room 646, arch storage/ticket-shots/shots-1128a/FIX.317),
filed at the arch coordinator's request.

## Handoff / resume

Updated: 2026-11-28 CET
Commit: none
Implemented: nothing
Validation: none
Next action: fix the picker and add the test
Blockers / unverified: none

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: 646111599 (2026-11-28) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Closed 2026-12-11 (Track C triage)

Verified: tests/test_verify_tickets.py RoomPickerTest (file:line numbers are no room, in the title and the prose picker) passes on this tree (23 tests OK); rooms_of() in tools/verify_tickets.py applies the rule.
