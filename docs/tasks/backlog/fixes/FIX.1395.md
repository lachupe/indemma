---
id: "FIX.1395"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Each level of every plant with authored levels draws its own picture through the full model's material, and no level file holds a picture", "visual": "Bilberry and heather at their last level show whole small bushes lit alike from all sides"}
topic_plan: "self"
fast_check: "test_plant_levels.py packs a made plant and samples its far level; every level file is checked for pictures and names"
deep_check: "far_levels_smoke builds each piece with authored levels; one picture near and far on the picture machine"
landed: "f9d6af5a9216 2026-12-22"
implementers: ["Vegetation", "e0f06ebb-e2f5-5894-a9cd-12baaa4c4a24"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 02", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["test_plant_levels.py"], "source": "storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "f9d6af5a9216 2026-12-22", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
---

# FIX.1395 — Far bilberry and heather bushes draw giant single leaves, and the free shrubs change detail at twice the intended distance
## Goal and scope

Request: found by the vegetation session on 2026-12-21 while taking over FEAT.113 (the user: "Pick up vegetation track. We landed some, but we did not replace most."; earlier on the same bushes: "we need properly working LOD on the distance").
Outcome: a plant's distance levels draw with the picture they were made for. One tool installs a plant with its levels so that no level can bring a texture sheet, a material name or a one-sided card of its own. The game's switch sizes are written as sizes on the screen, with no camera angle in them.
Out of scope: other switch distances (FEAT.113 judges them with pictures and GPU times), new plants, the bushes drawn in code.
Depends on: nothing.
Constraints: one material per surface for all levels of a mesh (Godot); models are never decimated (docs/current/model-process.md).

Fact and owner: `mesh.levels`, owner `src/runtime/render/model_meshes.gd:leveled`; unchanged. The levels' files are written by `tools/plant_levels.py`.

## Acceptance

- Bilberry and heather at the distance of their last level show whole small bushes, not single large leaves.
- Their far cards are lit alike from all sides, with no dark or flickering side.
- The four free shrubs look the same as before up close, and change level at the same distances as before (within 2 %).
- No level file of a piece in `data/props/imported_pieces.json` holds a picture, and each of its materials has the name of one of the full model's.

## Validation

test_plant_levels.py and far_levels_smoke.
Capture rooms: 2226
The picture that decides is the line-up of each shrub's levels, from the front and turned round, before and after:
`tools/bush_lineup.gd --levels=tevy_bilberry_bush,tevy_heather_clump,tevy_hazel_shrub,tevy_juniper_shrub`.
Room 2226 is the room FEAT.113's comparison used.

## Decisions and evidence

- Cause 1 (2026-12-21, read from the files): the last level of bilberry and heather (88 triangles, cards) has a sheet of its own (whole bushes seen from the side). `NatureMeshes.with_lod_blocks()` builds one surface with the full model's material, so the cards draw the leaf sheet. Pictures of both sheets: `<storage>/topics/vegetation-1221/atlas.png`.
- Cause 2: the cards are two sets of triangles in one plane, one for each side, made for a one-sided material. The full model's is two-sided, so both sets draw in one plane and the wrong one shows its normal turned over. The tool moves each side out by 1 % of the size, so the side that faces the viewer covers the other.
- The switch keys assumed a camera of 75 degrees; the game's is 40 (`DrawReach.FOCAL`). The intended 5, 15 and 40 m for a bush 1.4 m high are 10.5, 31.6 and 84 m in the game. Decided by the vegetation session: keep what the game does today (200, 66 and 25 pixels high on the screen) and drop the angle. Halving the distances would bring the cards to 2.5 m on the Laptop preset (its allowed error is 6 pixels, not 1).
- Rejected: a surface of its own for the far cards (one more draw call for each plant); leaving the cards out (their 88 triangles are the good distance level the user asked for).

## Handoff / resume

Updated: 2026-12-21
Commit: none yet
Implemented: in work on `fix/1395-far-shrubs-1221`
Validation: none yet
Next action: write the tool, install the four shrubs again, gate
Blockers / unverified: seen in the files and the code; not yet in a picture of the game

## Note 2026-12-22

2026-12-22: gate PASSED on daf4739484 (job plants-gate-1395b). Pictures ordered from pictures-and-tests (message 3de534a58842); fresh review running.

## Note 2026-12-22

2026-12-22: fresh review on daf4739484: LAND after pictures, no blocking defect (<storage>/topics/vegetation-1221/review-fix1395.md). Low findings left open: no test on LEVEL_PIXELS/lod_keys; far_levels_smoke skips pieces whose files are missing; the store pack still holds the 28 pictures no longer in data/release/props.txt (needs push --prune). Pictures pending.

## Note 2026-12-22

2026-12-22: line-ups before (9bb3d5e71c) and after (daf4739484) drawn by the game's own meshes, <storage>/topics/fix1395/laptop/pairs.jpg: bilberry and heather's last level went from giant leaves and bars to whole small bushes, front and turned; every other level looks the same. Seen and left: a flat horizontal card in the bilberry, the far heather denser and darker than its near levels. Room 2226 in the game: not yet, first try stopped by the laptop's memory guard, retry about 02:15 to 02:45.

## Census follow-up reviewed, 2026-12-22

Commit 585626e639 (the asset census: a model that holds no picture owns none), in the 13:00 package: independent review LAND, this commit only, not the ticket's pictures. Proof: tests/test_asset_census.py test_a_model_without_a_picture_owns_none, red with the parent's function, green with the commit's. On the real tree (21132 files) exactly 24 statuses change, the old far-level pictures of the four Tevy shrubs; problems 35 to 11, no picture of the release set loses its status. Low, left open: no test for a .glb with only external image URIs or an empty images list.

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 02

- reviewer: Stabilize evidence review, Sonnet worker list 02
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: test_plant_levels.py
- source: storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
