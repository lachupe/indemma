---
id: "FIX.564"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "House kit track"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
landed: "4837e3de09c9 2026-12-25"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.564 — A hand open_water side kind draws boulders and land where no water room lies beyond (Tharbad docks 119659 south)
## Goal and scope

On the Docks 119659 (Tharbad) holds a hand side kind open_water on its south side (tools/place_by_hand/tharbad.json, MAPEDIT.480: "draw water to the south"), but the bake draws boulders and flat land south of the dock (verifier 2026-11-15). Its south way leads to The Greyflood 11597, which the city's frame lays a storey lower in the row north (MAPEDIT.425: the river under the city), so no water room lies beyond the side. A hand open_water side should draw water beyond the side whether or not a water room is there.

## Acceptance

- 119659's south side shows open water at the dock's foot, no land or boulders.

## Validation

A preview bake of Tharbad with a capture of 119659 south; quick gate.

Named checks: a new test: test_hand_open_water_side.py (to be written by the fix: a hand open_water side draws water, no land or boulders).

## Decisions and evidence

Filed 2026-11-19 by the pack-1119 helper C (laptop) from MAPEDIT.480; no existing FIX found (task_index find: open_water).

## Handoff / resume

Updated: 2026-11-19 (filed by pack-1119 helper C)
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing
Validation: none
Next action: make the side drawer honour open_water with no water room beyond
Blockers / unverified: none

## Capture

Capture rooms: 119659
Look from the south at the dock's foot.
## State note (2026-12-17, old bugs batch 9)

Still open; needs a picture of today's main. What changed since filing: the room's baked waterfront (rooms.json.gz 119659:
quay, planks, water_sides east, south, west; the FIX.73 reading) gives the instance's surround its south water
(GroundKinds.sea_sides() reads waterfront water_sides), so the water beyond the south side no longer hangs on the open_water
side kind. FIX.807's laptop picture of 2026-12-04 (storage/dev-1204/fix807/f807-119659.png) shows the planks and a flat plane
beyond the south edge, but boulders still lie along that edge either side of the plank steps down the south way ("The
Greyflood, 1 storey down"): they look like the way's or the edge's dressing, not land, and their drawer is not known.
Picture wanted: 119659 play-south and side-south, daylight, on today's main; then find which drawer stands the boulders.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
