---
id: "FIX.1047"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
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

## Handoff / resume

Updated: 2026-12-10 CET
Commit: none
Implemented: nothing yet
Validation: red on main: <storage>/tmp/indemma-gate-4027414/tests/stairs_smoke.log
Next action: after pkg16bake lands, run stairs_smoke on main and group the reds by cause.
Blockers / unverified: pkg16bake
