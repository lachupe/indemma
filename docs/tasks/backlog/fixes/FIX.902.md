---
id: "FIX.902"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.902 — Random exits: fog at the exit (the user: "open side, arrow and random exit fog for randoms")
## Goal and scope

A way to a room not across its side (the night plan's 378 forest and maze exits). The user, 2026-12-04 (taste calls of the 12-03 night plan, relayed by the coordinator; storage/coordinator/DECISIONS.md): "open side, arrow and random exit fog for randoms". The built default stays (an open side and an arrow naming the far room); MUME's random exits (the exit flag RANDOM) get fog at the exit. Where another room's wall stands on the same line, it stays and the way is its marker (Cities' reading, accepted by the coordinator). Caves owns the fog; Cities owns the sides.

Fact and owner: new: way.random_fog (the fog at a random exit), owner to be named with the code

## Acceptance

- Every visible exit flagged RANDOM shows fog at its exit; no other exit does.
- The open side and the arrow stay as built.

## Validation

A smoke on a synthetic room with a RANDOM exit; one look on a real room after the bake.

## Decisions and evidence

Night plan 12-03 Q1; the user's words above.

## Handoff / resume

Updated: 2026-12-04 (Europe)
Commit: none
Implemented: nothing yet
Validation: none
Next action: find where an exit's marker is drawn (RoomExits.way_marker()) and add the fog there, one owner
Blockers / unverified: none
