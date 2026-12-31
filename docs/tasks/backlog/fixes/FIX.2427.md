---
id: "FIX.2427"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["de48da871a7bbaba548a05805d9c27a8"]
verification: {"scenario": "In 5770 the found door east reads as a door of its wall"}
topic_plan: "self"
fast_check: "a check of the rule that fails before the fix"
deep_check: "landing gate and a picture from the stored camera"
track: "Bugfixing"
landed: "e97285c9b0f8 2026-12-31"
landed_work: "23a0e9bc1645"
visual_proof: {"landed": "e97285c9b0f8 2026-12-31", "scope": "35999ba52501564feef9f282f82927d0268f21062cd74086abccf04d924e4a4f", "cameras": ["5770|4693.29:11.14:791.83:60.3:33.5"], "pictures": ["<keep>/finds/after-pictures/FIX.2427/072ef82a5d53ae0e32fa875491cad9eca5752a5b5e78fde13b55391b466bb62a-2026-12-31-own-camera.png"], "condition": null, "head": "cf91cbf3ad17567dfcf8eee134f8f8fe5f6df548", "reason": "yes: room 5770 east, the panel between the two timber posts is now a dark wooden plank door with battens, where the player's picture has stone blocks; the stone to both sides is wall (FIX.2427/own-camera)"}
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "7905a77fa8", "verdict": "land", "check": ["test_edges_door_look.py", "covered_side_leaf_smoke"], "source": "<storage>/topics/bugfixing-1230/review-362.md", "landed": "e97285c9b0f8 2026-12-31", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
closed: "2026-12-31"
---

# FIX.2427 — Path to the Inn: the hidden door east is drawn as a stone wall panel in a timber frame
## Goal and scope

Request: the user, 2026-12-30, by #createticket, client 0.6.0. The words verbatim:

> why is this door out of stone

Room 5770 (Path to the Inn), request de48da871a7bbaba548a05805d9c27a8, picture `<keep>/finds/request-pictures/de48da871a7bbaba548a05805d9c27a8.webp`, camera `{"fov_degrees": 40, "heading_degrees": 60.3, "looking_down_degrees": 33.5, "position": [4693.29, 11.14, 791.83]}`.

Outcome: as under Acceptance, cured at the cause for every place of the kind.
Constraints: a change of bake code or hand layers waits for the next planned bake; say so in the ticket (docs/contracts/bake-rules.md).

## Acceptance

- The found east door of 5770 reads as a door that fits its timber-framed wall, not as a slab of masonry.
- The rule holds for every found hidden door in a timber-framed wall, not for this room alone.

## Validation

A check of the rule that fails on the state of 2026-12-30 where one can be written, then a picture from the stored camera.

## Decisions and evidence

Read from the picture and the data at filing, not run in the game:

- The picture shows large panels of stone blocks between brown timber posts on the east side, with nothing that reads as a door. The console shows `open exit east` and `close exit east` typed just before.
- Map seed: 5770 east to 5773 is a door with the flag HIDDEN, no name of its own but `door`. A hidden door may be made to look like its wall on purpose; here the leaf was already found and opened, so the question is which look a found hidden door in a timber house wears.

## Handoff / resume

Implemented: nothing yet
Next action: Bugfixing

## Note 2026-12-30

Still so on main (2026-12-30), not cured. Cause: the old_stone* wall kits in data/props/wall_kits.json say leaf: stone though the kit's own leaf is timber; bake/edges/door_look.py:425-430 gives a hidden door the material stone and way_sides.py:374 makes it a plain slab. 19 hidden ways of the kind. Decision (Bugfixing session, from the user's words 'why is this door out of stone'): once found, the door wears the kit's own timber leaf; before it is found nothing changes. Only hidden doors change, not the kits' other doors. Bake edge/door look: goes with a later bake, never a bake of its own.

## Independent review 2026-12-31 · 72c80daff2 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 72c80daff2
- verdict: land
- check: test_edges_door_look.py, covered_side_leaf_smoke
- source: <storage>/topics/bugfixing-1230/review-324.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Verification 2026-12-31: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.2427/072ef82a5d53ae0e32fa875491cad9eca5752a5b5e78fde13b55391b466bb62a-2026-12-31-own-camera.png

## Independent review 2026-12-31 · 7905a77fa8 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 7905a77fa8
- verdict: land
- check: test_edges_door_look.py, covered_side_leaf_smoke
- source: <storage>/topics/bugfixing-1230/review-362.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
