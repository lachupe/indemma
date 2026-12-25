---
id: "FIX.1413"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Every piece with authored levels draws those levels and no other, and each level covers the full model's outline", "visual": "Hazel and juniper at their last level show whole shrubs from the front, turned round and from 40 degrees above"}
topic_plan: "self"
fast_check: "test_plant_levels.py: every installed level covers at least 80 % of the full model's outline"
deep_check: "far_levels_smoke builds each piece with authored levels; the line-up in the game's renderer"
implementers: ["Vegetation", "e0f06ebb-e2f5-5894-a9cd-12baaa4c4a24"]
landed: "471a154972b8 2026-12-23"
landed_work: "cb1609414a29"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1413 — Hazel and juniper shrubs fall apart into loose shards in the far distance: the automatic outline level draws a hull through a see-through leaf sheet
## Goal and scope

Request: the user on these shrubs: "we need properly working LOD on the distance"; "it might be OK to be more expensive in a close up". Found by the vegetation session in FIX.1395's line-ups.
Outcome: hazel, juniper, bilberry and heather have a last distance level of many small cards that show the whole shrub with its gaps, drawn from their own full models. The game adds no level of its own behind authored ones.
Out of scope: the nearer levels, the sizes at which levels change.
Depends on: FIX.1395 (the branch stands on its commit daf4739484).
Constraints: one material per surface for all levels of a mesh (Godot); models are never decimated (docs/current/model-process.md).

Fact and owner: `plant.level_files`, owner `tools/plant_levels.py:pack`.

## Acceptance

- All four shrubs at 150, 66 and 25 pixels of screen height show whole shrubs from the front, turned round and from 40 degrees above: no shards, no dark lines where cards meet, no spikes, no filled plates.
- Their last level has at most about 200 triangles, and its brightness is within 15 % of the full model.
- Every piece with authored levels draws those levels and no other.
- Every installed level covers at least 80 % of its full model's outline.

## Validation

test_plant_levels.py and far_levels_smoke.
Capture rooms: 2226
The picture that decides is the line-up as the game builds it, before and after:
`tools/bush_lineup.gd --levels=tevy_hazel_shrub,tevy_juniper_shrub,tevy_bilberry_bush,tevy_heather_clump`.

## Decisions and evidence

- Cause (2026-12-22, rebuilt offline): the hull behind the last authored level kept the leaf sheet's UVs. Juniper's drew .08 to .12 of its square at 25 pixels where the full model draws .28 to .31. Hazel's drew enough area, but in the wrong places (overlap with the full model .42 to .53). Without the cutout the same hull is a closed round body. Pictures: `<storage>/topics/vegetation-1221/fix1413/hull-hazel.png` and `hull-juniper.png`.
- The hull is removed (decided by the vegetation session): of the four pieces with authored levels only these two got it, and with cards of 96 triangles none would.
- Triangles, full model and levels: hazel 11672, 2554, 1070, 96; juniper 14460, 2706, 1184, 96.
- Offline, from the installed files at 25 pixels: overlap of the cards with the full model .54 to .68 for hazel (the level before: .58 to .71) and .74 to .82 for juniper (.77 to .83). Pictures: `<storage>/topics/vegetation-1221/fix1413/final-both-25.png`, `-66`, `-200`.
- Seen and left: hazel's cards are fuller than its airy full model from the side; dark seams show where cards cross; a card seen exactly edge-on draws a spike about one pixel wide that can stand out of the outline.
- The outline test catches a collapse like juniper's (.37) but would have passed hazel's hull (.88).
- Round 2 (2026-12-22, all four shrubs) replaces the 96-triangle cards described above. Cause of the dark lines: between a card's two sheets one sees the back of the far sheet, whose normal is flipped. Cause of the spikes: big cards seen edge-on and sampled at a coarse mip. Now about 90 small single-sheet cards, each drawn from the leaves it stands for, with their normals.
- Triangles, full model and levels: hazel 11672, 2554, 1070, 180; juniper 14460, 2706, 1184, 180; bilberry 9124, 2834, 180; heather 8388, 1936, 180.
- Pictures, one sheet per size: `<storage>/topics/vegetation-1221/fix1413/fix1413-cards-150px.png`, `-66px`, `-25px`. No dark line, spike or plate seen in the new cards.
- Brightness against the full model over five views, at 150 / 66 / 25 pixels: hazel .94-1.07 / .95-1.08 / .97-1.08; juniper .92-1.03 / .90-1.02 / .83-1.14; bilberry .84-.94 / .85-1.02 / 1.05-1.37; heather .94-1.07 / .83-1.01 / .90-1.33. The 15 % limit is missed by bilberry and heather at 25, and by .01 to .02 in single views elsewhere.
- Outline: area more than one pixel outside the full model's at 150 pixels: hazel .024-.044, juniper .006-.014, bilberry .059-.122, heather .047-.113 (gaps between thin stems filled in).
- Weakest: heather from above (stems broken into dark scraps), dark leaf clumps in bilberry from the side.
- The outline test measured the plant without its node's scale, so its grid was wrong; heather read .75 and reads .94 with the size as placed. The 80 % limit stays. Half of the cards left out fails hazel, juniper and heather (.77, .75, .67), but not bilberry (.89).

## Handoff / resume

Updated: 2026-12-22 (CET)
Commit: 4c506495f4bb8d786cebd88cc8abfddfdb608b04 on `fix/1413-far-shrubs-1222`
Implemented: far cards of many small sheets for all four shrubs, hull removed, rows, provenance, release list, facts, docs and tests
Validation: test_plant_levels, test_model_stand_ins and test_release_credits pass; test_provenance_store passed before the last change to the outline test; offline pictures. No gate, import or Godot run
Next action: import, push the four plants' models and `*_levels_*.png` to the asset store, gate with far_levels_smoke, stand_ins_smoke, overlay_provenance_smoke and test_store_check, then the line-up
Blockers / unverified: the look in the game's own renderer, including how it treats normals on a sheet's back; the stand-in rows were derived offline, not by `tools/model_stand_ins.gd`; the new binaries are not in the store

## Note 2026-12-22

2026-12-22: seen in <storage>/topics/fix1395/laptop/pairs.jpg, level 3 of hazel (about 55 triangles) and juniper (65), same on main 9bb3d5e71c and on daf4739484. Shows under 25 px of screen height, about 83 m and more for a 1.4 m shrub on Balanced and Full. Read from code: NatureMeshes._far_level() adds _outline_far() after an authored last level of over 300 triangles; its hull takes the leaf sheet's UVs, so most of it is cut away. Direction: an authored far card for both, as bilberry and heather have, and no automatic hull behind authored levels.

## Brightness accepted by the Vegetation session, review done 2026-12-22

The 15 % brightness line is missed at 25 pixels: bilberry up to 1.37 and heather up to 1.33 times the full model (the old cards 1.8 to 3.6). The Vegetation session accepted this from the offline sheets; the user has not seen them yet. Fresh review of 4c506495f4: code sound, land after import, store push, smokes and an in-game line-up. The oak levels (FEAT.321) land first, because the store already holds the oak's props pack; then merge main here and push without --take-mine or --prune.

## Line-up in the game and the dark far cards 2026-12-22

Import green, far_levels_smoke and stand_ins_smoke green at d7c6aaca8c; overlay_provenance_smoke fails two checks on room colour layers, which this branch does not touch (parked test). Line-up in Godot, mean grey level before / far: hazel 34 / 36, bilberry 53 / 52, juniper 48 / 39, heather 45 / 28. Cause: the game lights a leaf's back with the author's normal (palette_cutout.gdshader turns it back after Godot turned it), the card maker cloud.py baked it turned; share of the card pictures from leaf backs: juniper .73, heather .58, hazel .04, bilberry .04. Heather's cards also came from too fine a mip. New far cards for these two, same card layout, no brightening; expected far / full at 150, 66, 25 px: heather .96 .99 1.72, juniper 1.00 1.04 1.28. At 25 px both miss the 15 % line; accepted by Vegetation until the game picture, because heather's full model itself goes dark there when its flowers fall out of the cut. Evidence: storage/topics/vegetation-1221/fix1413/game-look/cause.md. Next: after_bake_shrubs.sh there, look, store push, hand over.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
