---
id: "FIX.1413"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Vegetation"
verification: {"scenario": "Every piece with authored levels draws those levels and no other, and each level covers the full model's outline", "visual": "Hazel and juniper at their last level show whole shrubs from the front, turned round and from 40 degrees above"}
topic_plan: "self"
fast_check: "test_plant_levels.py: every installed level covers at least 80 % of the full model's outline"
deep_check: "far_levels_smoke builds each piece with authored levels; the line-up in the game's renderer"
implementers: ["Vegetation", "e0f06ebb-e2f5-5894-a9cd-12baaa4c4a24"]
stage: "in-progress"
branch: "fix/1413-far-shrubs-1222"
worktree: "mume3d-farshrub"
assignment: {"session": "e0f06ebb-e2f5-5894-a9cd-12baaa4c4a24", "name": "Vegetation", "machine": "archalpha", "worktree": "mume3d-farshrub", "branch": "fix/1413-far-shrubs-1222", "started": "2026-12-22T02:26:05Z"}
---

# FIX.1413 — Hazel and juniper shrubs fall apart into loose shards in the far distance: the automatic outline level draws a hull through a see-through leaf sheet
## Goal and scope

Request: the user on these shrubs: "we need properly working LOD on the distance"; "it might be OK to be more expensive in a close up". Found by the vegetation session in FIX.1395's line-ups.
Outcome: hazel and juniper have a last distance level of their own, crossed cards that show the whole shrub, drawn from their own full models. The game adds no level of its own behind authored ones.
Out of scope: the nearer levels, the sizes at which levels change, bilberry and heather.
Depends on: FIX.1395 (the branch stands on its commit daf4739484).
Constraints: one material per surface for all levels of a mesh (Godot); models are never decimated (docs/current/model-process.md).

Fact and owner: `plant.level_files`, owner `tools/plant_levels.py:pack`.

## Acceptance

- Hazel and juniper under 25 pixels of screen height show whole shrubs from the front, turned round and from 40 degrees above: no shards, no single dark blade.
- Their last level has at most about 100 triangles, and its colour is close to the level before it.
- Every piece with authored levels draws those levels and no other.
- Every installed level covers at least 80 % of its full model's outline.

## Validation

test_plant_levels.py and far_levels_smoke.
Capture rooms: 2226
The picture that decides is the line-up as the game builds it, before and after:
`tools/bush_lineup.gd --levels=tevy_hazel_shrub,tevy_juniper_shrub`.

## Decisions and evidence

- Cause (2026-12-22, rebuilt offline): the hull behind the last authored level kept the leaf sheet's UVs. Juniper's drew .08 to .12 of its square at 25 pixels where the full model draws .28 to .31. Hazel's drew enough area, but in the wrong places (overlap with the full model .42 to .53). Without the cutout the same hull is a closed round body. Pictures: `<storage>/topics/vegetation-1221/fix1413/hull-hazel.png` and `hull-juniper.png`.
- The hull is removed (decided by the vegetation session): of the four pieces with authored levels only these two got it, and with cards of 96 triangles none would.
- Triangles, full model and levels: hazel 11672, 2554, 1070, 96; juniper 14460, 2706, 1184, 96.
- Offline, from the installed files at 25 pixels: overlap of the cards with the full model .54 to .68 for hazel (the level before: .58 to .71) and .74 to .82 for juniper (.77 to .83). Pictures: `<storage>/topics/vegetation-1221/fix1413/final-both-25.png`, `-66`, `-200`.
- Seen and left: hazel's cards are fuller than its airy full model from the side; dark seams show where cards cross; a card seen exactly edge-on draws a spike about one pixel wide that can stand out of the outline.
- The outline test catches a collapse like juniper's (.37) but would have passed hazel's hull (.88).

## Handoff / resume

Updated: 2026-12-22 (CET)
Commit: 968aab74d0cb0af4293107a41b6f92b84153217c on `fix/1413-far-shrubs-1222`
Implemented: far cards for both shrubs, hull removed, rows, provenance, release list, facts, docs and tests
Validation: offline pictures and measurements only; no gate, unit test, import or Godot run on this commit (machine rule of 2026-12-22)
Next action: push the new files to the asset store, import, gate with test_plant_levels.py and far_levels_smoke, then the line-up
Blockers / unverified: the look in the game's own renderer; the stand-in rows were derived offline, not by `tools/model_stand_ins.gd`; the new binaries are not in the store

## Note 2026-12-22

2026-12-22: seen in <storage>/topics/fix1395/laptop/pairs.jpg, level 3 of hazel (about 55 triangles) and juniper (65), same on main 9bb3d5e71c and on daf4739484. Shows under 25 px of screen height, about 83 m and more for a 1.4 m shrub on Balanced and Full. Read from code: NatureMeshes._far_level() adds _outline_far() after an authored last level of over 300 triangles; its hull takes the leaf sheet's UVs, so most of it is cut away. Direction: an authored far card for both, as bilberry and heather have, and no automatic hull behind authored levels.
