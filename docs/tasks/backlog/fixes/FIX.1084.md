---
id: "FIX.1084"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "463cb4df7c04 2026-12-11"
stage: "shots"
stage_note: "landed 2026-12-11; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1084 — ceilings_smoke reads a hand ceiling rise from readings.json only: the east temple's hand 8.0 in layout_hand.json (119746) reads as a reading drawn too high
## Goal and scope

ceilings_smoke failed one check on the pkg27 bake (8b33bca5bd), in the retest of 2026-12-11: `Room 119746's ceiling rises 4.0
as said (the reading, cap inf): lift 2.4 and rise 5.6`. By the Dark Altar has a hand rise of 8.0 in data/overlays/layout_hand.json
(MapOverlay.SPACES, loaded over the readings; the east priest's temple, the user 2026-12-10, fa99bd1aac). The game draws that 8.0
(lift 2.4 + rise 5.6), as the hand says. The smoke took "the hand's value" from readings.json alone, so it expected the reading's 4.0.
Not FIX.1019's cause (a read rise lost under the room above's cap).

Fact and owner: no fact row; the drawn rise is RoomCeiling.outline_of() (src/runtime/rooms/room_ceiling.gd), unchanged. Test only.

## Acceptance

- ceilings_smoke takes the hand's rise from the overlay the game loads (every layer over the readings), in the readings block and
  the out-of-sight block; green on the pkg27 bake.

## Validation

`./run.sh --quiet --headless --script tests/ceilings_smoke.gd -- --map=$(tools/store_paths.py map)`, then the branch's quick_gate.

## Decisions and evidence

Notes: the storage folder, tmp/hunt/mapreds-notes.md. Before: 4427 checks, 1 failed (119746); hand wins 10.

## Handoff / resume

Updated: 2026-12-11 CET
Commit: fix/retest-map-reds
Implemented: tests/ceilings_smoke.gd: the hand value is visuals.resolve(world, id).ceiling_rise where it differs from the reading;
the out-of-sight rooms skip any room the overlay gives a rise.
Validation: ceilings_smoke alone on the pkg27 bake: 4427 checks, green; hand wins 11.
Next action: none
Blockers / unverified: none

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (463cb4df7c 2026-12-11 ceilings_smoke reads a hand rise from every layer over the readings); not re-verified by picture.
