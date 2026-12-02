---
id: "FEAT.360"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
stage: "user"
branch: "fix/batch-d@ed89f21c9"
stage_note: "verified by shots 2026-11-26: tool feature, needs no look: python3 tools/place_walls_census.py --miniatures --json runs on main a597fd4f1 and reports the four classes over 490 miniatures (la"
verified_before: "2026-12-02"
---

# FEAT.360 — Miniature wall detectors: four classes counted from the shipped world (batch D1)
## Goal and scope

Batch D1 (decided by Fable, 2026-11-26; plan storage/packages/batch-d-plan.md). `python3 tools/place_walls_census.py --miniatures [--rooms=ID,...] [--out=DIR] [--json]`
counts four classes of fault at miniatures from the shipped world (side_pieces.bin, the edge table) and data/overlays/found.json. A miniature is a
found space drawn small and no cave: an in-place one (display `miniature`, rooms on the land at found's `realised` rects) or a frame of kind
`miniature` or `portal` (a portal only when an icon says a building). Classes, each only to fall once batch D lands:
- `land_sides` (D3, FEAT.216 point 3): a land room's side pieces (frame 0, not a kit's, a ring's or a door's) along a miniature's footprint.
- `door_bare_side` (D4): a side with a door or arch (a closure door, or an entrance row of kind doorway, archway, portal, gate, gateway) and a gap of 2 units or more in the wall course outside the opening.
- `closed_across_way` (D4, MAPEDIT.907): a closing piece (not a door's, a gate's or a threshold's) or a ring piece inside the opening of an `opening` or `drawn` way, or of a model's entrance.
- `plate_no_room` (D2, FIX.653): a footprint cell of an in-place miniature with a ground plate (floor_by `cells`) that no room takes on any storey.
Owned paths: tools/place_walls_census.py, tests/test_place_walls.py (class Miniatures).

## Acceptance

- The four counts and their room and space lists print from the shipped world; `--json` and `--out` give them for a bake verify's warn bands (after D5).
- Rule tests on made miniatures (no map pins): a land piece on a footprint, an L-shaped house with a cellar and an empty corner, a door with and without wall course, a wall or ring across a way, a model entrance, a cave is no miniature.

## Validation

`python3 -m unittest tests.test_place_walls`; tools/quick_gate.sh plain.

## Decisions and evidence

Counts on main 080467e89's world, 499 miniatures (in place 148, frame `miniature` 87, frame `portal` 264): land_sides 1269 findings in 253
miniatures (1049 land rooms); door_bare_side 124 in 62; closed_across_way 682 in 138; plate_no_room 11 in 4 (FIX.653's cell (344,-85) of
space:a-musty-old-room among them). Tickets: MAPEDIT.1145 (13233 north) lands in door_bare_side and closed_across_way at 13233:north|13234:south;
MAPEDIT.1128 (9697) lands in closed_across_way (thicket across the west door; a hedge counts as a course, so no door_bare_side); MAPEDIT.1144 (13235
north) is not reproduced as that side (held `palisade`, nothing laid) but the hut's west door side is door_bare_side (gap 7); MAPEDIT.907 (17235 south)
is not reproduced (a gate stands in the opening with wall halves either side; the way has no entrance row, so a wider model cannot be told); MAPEDIT.750 (5443)
is not reproduced (N, S, W each carry a closing course, gap 0). Known limits: no storey filter (a cellar's wall may stand for the room above);
a wall piece on a key shared with a miniature room counts as the land's when it is no kit's; the window of a way with no entrance row is 2 units.

## Handoff / resume

Updated: 2026-11-26
Commit: see the branch fix/batch-d
Implemented: the detector, the CLI and the rule tests.
Validation: tests.test_place_walls green; quick_gate plain.
Next action: D2 (plate), D3 (land sides), D4 (door and ring across a way) read their class from this tool.
Blockers / unverified: none.
