---
id: "FIX.1911"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "From the cave side at a seam, the wall beside the doorway reads as the cave's rock, not a flat smooth strip"}
topic_plan: "self"
fast_check: "a rule test over the seams with a baked wall"
deep_check: "picture at 34382 south"
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
landed: "ddcfd1466b58 2026-12-28"
landed_work: "24765a6e9ab4"
review: {"reviewer": "independent Opus reviewer (fresh, read only); its four corrections checked by the lead", "model": "opus", "day": "2026-12-28", "sha": "ddcfd1466b58", "verdict": "land", "check": ["side_one_drawer_smoke", "cave_way_drawn_smoke"], "remaining": "the rock on these pieces is darker than the cave around it, its own ticket", "source": "storage/bugfixing-ten-1227/review-1911.md", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413", "landed": "ddcfd1466b58 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1911 — A cave-kit half wall beside a gate stays flat-coloured towards the cave
## Goal and scope

Request: split from FIX.1802 by the lead session, 26 Dec 2026, after the user's FIX.1802 report was cured above the door.
Outcome: the half wall flanking a gate, seen from a cave, wears the cave's rock instead of a flat palette colour.
Linked: FIX.1802 (the seam face above the wall), FIX.1676 (House kit, 4a52289dcb: cave_look), FEAT.399 (the cavekit files are due to go).

## Acceptance

- At 34382 south the strip right of the door reads as rock, and every seam with a baked wall does the same (at most 37 of 169).

## Validation

A rule test over the seams with a baked wall; a picture at 34382 south.

## Decisions and evidence

Node: SideDraw/Tile_785_0_26_-53/Kit_34382_south__34405_north/Side_kit_cavekit_template-wall-half, mesh template-wall-half, palette.gdshader (flat colour), drawn by SideKitDraw from the baked side pieces; x 1.9..4.1, z 7.06..8.04 from 34382, in front of the dwarven lining. FIX.1802's seam face only covers above the wall.
Count: at most 37 of the 169 shell seams (those with a baked wall); the piece is chosen at run time, so not counted exactly.
Picture: <storage>/bugfix-1226/1802-pics/34382-south-b80818b535.png (strip right of the door).

To check first (by reading 6080e95650, not measured):
1. SideKitDraw.cave_look() already gives a wall piece the cave's rock, but returns the old look when WallKits.stone_of_file(path) is empty. Is it empty for this cavekit file?
2. Does cave_rock() give a rock on this edge?

Two ways: let the piece wear the rock, or have our own piece or the cave shell draw that half wall (FEAT.399 removes the cavekit files anyway).

## Handoff / resume

Updated: 2026-12-26
Commit: none
Implemented: none
Validation: none
Next action: the two checks.
Blockers / unverified: the count.

## Note 2026-12-26

Second example: the gate 8137 west / 8138 east reads as a flat tan panel with an arched opening from 8137. Its piece is SideDraw .../Kit_8137_west__8138_east/Side_kit_cavekit_gate-rock (mesh gate-rock_gate-rock), between hewn wall halves. Picture: <storage>/bugfix-1226/1802-pics/c8137.png; the same on b80818b535 (before-c8137-b80818b535.png). That it is flat for the same reason as the half wall is not shown.

## Independent review 2026-12-28 · ddcfd1466b58 · independent Opus reviewer (fresh, read only); its four corrections checked by the lead

- reviewer: independent Opus reviewer (fresh, read only); its four corrections checked by the lead
- model: opus
- day: 2026-12-28
- sha: ddcfd1466b58
- verdict: land
- check: side_one_drawer_smoke, cave_way_drawn_smoke
- remaining: the rock on these pieces is darker than the cave around it, its own ticket
- source: storage/bugfixing-ten-1227/review-1911.md
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
