---
id: "FIX.1035"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "729712f23253 2026-12-10"
stage: "shots"
stage_note: "landed 2026-12-10; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1035 — Kit walls stand on open land at the tent camp (14415, 14417): the town wall the bake now lays
## Goal and scope

tests.test_house_walls_baked is red on the bake of 2026-12-09 (and on main): "kit walls on open land" names 14415 Track through the
Tents and 14417 A Large Open-Air Tent. Their closed sides 14415:west, 14415:north and 14417:west carry the coarse reading
town_wall in data/world/edges.json.gz, and side_pieces.bin now holds kit wall pieces on them in the world frame. Until the
landing of 06760f44c0 ("a city's walls, gates and entrances are the bake's as any side") those sides were listed in the side
file's header `city` and drawn by the game, so the houses census (docs/tasks/houses/census.py) never saw pieces on them; the
bake lays them now (the commit: "of the 115, 75 laid") and the census reads them as the tents' own kit walls.

The user, 2026-11-23: "the walls of the wall kits literally never appear in open terrain". So the finding is real for the
camp: a kit wall stands beside two open-air tent rooms.

Fact and owner: face.wall (the side stage; `tools/facts.py who face.wall`); the building answers are docs/tasks/houses rows (tests/test_house_walls.py).

## Acceptance

- tests.test_house_walls_baked is green on a bake: the camp's sides are drawn by something that belongs on open land (a camp fence, a tent model, or no wall), or the two rooms carry a house answer or a named exception with its reason.
- No entry is added to an allowance list without that reason.

## Validation

tests.test_house_walls_baked on the next bake; a look at the camp (311,-244 to 311,-248).

## Decisions and evidence

- 2026-12-09 Diagnosis (after-bake worker): class B (bake side, needs a bake) or a house answer (data); not a stale test. The test and the census did not change; the pieces are new in side_pieces.bin since 06760f44c0. Evidence: data/world/edges.json.gz rows `14415:west|`, `14415:north|`, `14417:west|` (kind closed, coarse town_wall:311.-244.0 / 311.-248.0); docs/tasks/houses/census.py:270-277 (a kit piece of frame 0 on an edge the room owns makes the row "kit walls"); log `<storage>/tmp/hunt/afterbake/py/test_house_walls_baked.py.log`.
- Not decided here: what a camp's town wall is drawn with. Whether the other town-wall sides the bake now lays stand beside rooms the census does not look at was not checked.

- 2026-12-09 Decision (the Bug Fixes session): a regression of 06760f44c0 to be settled by what those sides showed before, not a design question. Found: the pieces the bake lays on the three sides are the town ring's own models (side_pieces.bin meshes Town_Wall_Stone_Module and Town_Wall_Corner_Tower), the same wall the game drew for the header's `city` sides in the earlier world (no pieces in its side file, the keys in `city`). Nothing new stands there. The fault is the census: docs/tasks/houses/census.py piece_table() called every mesh named "kit:" a building's kit wall; a ring's model (place_walls_census.RING_MESHES, the one list) is the town's wall. Class C. Done on fix/after-bake-faults: piece_table() leaves the ring's models out; tests.test_house_walls_baked is green on today's world.

## Handoff / resume

Updated: 2026-12-09 Europe/Riga
Commit: none
Implemented: the census reads a ring model as the town wall
Validation: none
Next action: none
Blockers / unverified: that the game drew the same ring models there before is read from the side files (keys in the old header `city`, ring models now), not from a picture

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (729712f232 2026-12-10 The houses census reads a town ring's model as the town's wall; the hi); not re-verified by picture.
