---
id: "FIX.960"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.960 — 13065 Below a Crumbling Tower: its way down to 13066 is planned off the land (door_ways_down red on main)
## Goal and scope

tests/door_ways_down_smoke.gd is red on main (bf5207880 and later): "13065's way down (slope), under the land, is marked for the land's hole". 13065 Below a Crumbling Tower's way down to 13066 Dunland Trail is planned as a flat path at height 0 with land false, drawn by 13065, while 13066's end plans the ladder up the land face (land true, drawn by 13066): two plans for one pair. The path lies under the land." adds the row>

## Acceptance

- One plan for the pair 13065/13066, the same from either end (GroundWays.plan(): "The same for either end"), on the land.
- door_ways_down_smoke passes on a fresh bake.
- The cause removed for every room it moved, not this pair alone.

## Validation

A probe of the pair's frames and plans (frame_of, land_holds, GroundWays.plan both ways); door_ways_down_smoke after the bake; quick_gate.

## Decisions and evidence

- Release keep 20261205-215542: 13065 down a ladder, land true, builder 13066, no keep_spot. Release keep 20261206-053655: a slope/path, land false, builder 13065, keep_spot true (WayRules.into_hand_space(): 13065 and 13066 in different frames). found.json's space:crumbling-tower-1119 (rooms [13663], front 13065 up) is the same in both.
- Suspects landed between: 0b679f5d34 (FIX.934 slice 4, a ruin with a chosen model stands it), fae01300b7 (found spaces that bind in no room: the rules run).

## Handoff / resume

Updated: 2026-12-06 (Blue Mountains)
Commit: none
Implemented: nothing yet
Validation: none
Next action: run the pair probe once no package gate runs; bisect the two suspects
Blockers / unverified: none
