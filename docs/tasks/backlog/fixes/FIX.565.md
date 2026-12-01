---
id: "FIX.565"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.565 — Empty cells inside a town space drawn as closed box houses (Tharbad 11545 west, 11602 east)
## Goal and scope

A cell left empty inside a town space's frame (between its rooms) is drawn as a closed box house (SpaceNesting.holes(), FIX.540's note). The user does not want them: MAPEDIT.825 ("remove this fake house west" of The Old Tower Street 11545; after the hand widened the room over the cell, the verifier still saw "the grey walled box still stands (roof gone, walls left)") and MAPEDIT.921 ("this room has to be normal size room, also without a fake building to the east" at Outside the South Gate 11602). Hand data cannot remove them: a room stretched over the cells is what the user rejects in 921.

## Acceptance

- An empty cell inside a town frame is drawn as open ground (the street's or the town's floor), not as a closed building, unless a hand or a reading says a building stands there.
- MAPEDIT.825 and 921 show no box house beside their rooms.

## Validation

A preview bake of Tharbad (tools/preview_bake.sh) with captures of 11545 west and 11602 east; quick gate.

## Decisions and evidence

Filed 2026-11-19 by the pack-1119 helper C (laptop) from MAPEDIT.825 and 921; no existing FIX found (task_index find: fake house, holes, SpaceNesting).

## Handoff / resume

Updated: 2026-11-19 (filed by pack-1119 helper C)
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing
Validation: none
Next action: find where the town frame's empty cells get their closed house (SpaceNesting.holes()) and stop it for a cell a hand cleared
Blockers / unverified: none
