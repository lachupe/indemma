---
id: "FIX.1047"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "79f450773333 2026-12-10"
stage: "shots"
stage_note: "landed 2026-12-10; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1047 — stairs_smoke on the real map: 11 ways end off a storey, outside their room or into the void (main after pkg15bake)
## Goal and scope

stairs_smoke's real-map pass fails 11 ways on main's bake since pkg15bake (seen first in the after-bake run r1 and again
in fix/baked-fixture's gate, 2026-12-10): ways whose foot goes down to no storey (112485 ladder, 2735 rope ladder,
100525 slope, 101445 and 101440 stairs, 101960, 105345 and 1055 trapdoors), one leaving its room's footprint (112485,
2735), one standing in the way down (111170) and two looking into the void from the hole (101680 climb, 100835 slope).
Not in the landing gate. Re-measure after pkg16bake (layout pieces), then find the common cause.

Fact and owner: way.* rows (tools/facts.py who way); to be named with the cause.

## Acceptance

- stairs_smoke green on the real map; the cause removed at its owner, not per way.

## Validation

stairs_smoke, way_placement_smoke (FIX.1042), test_way_supports; quick_gate.

Slice (2026-12-10, bug fixes session, on fix/795-way-records with FIX.795): the six left after FIX.795's records, measured on
main's bake with probes. (a) 112485, 2735 (rooms 0.5 wide) and 101440 (a miniature at 0.5): LocalSpaceRoot.unstretch_by() gave the way's
pieces and lids the room's true proportions, so their height was scaled by the drawn scale (4.60 drawn 3.25, 2.30 drawn 1.15) and their
width past the hole the bake cut. A way and its lid stand in the room's units, the hole's and the reach's; they are out of the unstretch.
(b) 100835, 100525: shell-cut natural slopes, which the cave shell draws (WayMouth.lays_piece() false): stairs_smoke takes them as the
shell's, nothing built here. (c) 111170: its rope ladder up is joined at the post of its way down's column (RoomWays.well_places(),
"post", placed with no clearance by the bake on purpose); stairs_smoke's one-well rule takes a post join as one well.

## Handoff / resume

Updated: 2026-12-10 CET
Commit: none
Implemented: nothing yet
Validation: red on main: <storage>/tmp/indemma-gate-4027414/tests/stairs_smoke.log
Next action: after pkg16bake lands, run stairs_smoke on main and group the reds by cause.
Blockers / unverified: pkg16bake

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (79f4507733 2026-12-10 FIX.1047: a way stands in its room's units; the shell's slopes and pos); not re-verified by picture.
