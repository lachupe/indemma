---
id: "FIX.2459"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "From 103155 the ground beside the guard room has the field's look, without bare patches or holes"}
topic_plan: "self"
fast_check: "a count over the baked world of places with bare ground beside them, that fails before the fix"
deep_check: "landing gate and a picture from the stored camera"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
landed: "811a72f02abc 2027-01-01"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "0e0d4848b0", "verdict": "land", "check": ["test_frame_land.py"], "source": "<storage>/topics/bugfixing-1230/review-342.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "811a72f02abc 2027-01-01"}
stage: "live"
stage_note: "Missing to close: camera unclear: the text of FIX.2459 names FIX.2430; say whose request it is with task_index.py set FIX.2459 --request=ID, or --drop-request=ID --note=WHY where it is only quoted \u00b7 planned: scenario \u00b7 From 103155 the ground beside the guard room has the field's look, without bare patches or holes"
---


# FIX.2459 — Last Bridge Fortress: beside the guard room the ground lies as bare pale patches with holes, not as the field round it
## Goal and scope

Request: found by Bugfixing on 2026-12-31 in the pictures for FIX.2430, not reported by a player.
Outcome: the ground beside a place seen from inside it is drawn as the land round it is, with no bare patch and no hole, whatever the bake lays there.
Constraints: a change of bake code or hand layers waits for a planned bake; the cause is found at the rule, not for this room.

## Acceptance

- From 103155, camera `103155:pose:4849.25:56.02:587.34:0:45.8`, the ground west and south-west of the guard room carries the field's own look, without dark holes.
- Counted: how many places show ground without its look beside them, before and after.

## Decisions and evidence

- Pictures: storage/topics/bugfixing-1230/p30-repeat.jpg and p30-main-ours.jpg. The same in repeated pictures, so it is not loading.
- Main 0fc22a6308 (baked world 237857c2) shows a small patch, main 1f7e3df2f8 (baked world dbe85e8a) a much larger one. Between them: src/runtime/world/frame_land.gd (e5652af203, FIX.2392, a frame land's chord along a shaped floor), the Last Bridge stairwell (d3c19e9902, 3c16fdaf46) and the bake. Which of these widened it is not known.

## Handoff / resume

Updated: 2026-12-31 (CET)
Implemented: nothing
Next action: find what draws the bare patch

## Note 2026-12-31

31 Dec, cause (found by one worker, checked in the code by Bugfixing): bake/side_pieces/frame_land.py make() marks every column held only by underground rooms as rock, however deep they lie, so the land draws no ground there and the surround fills it with untextured rock. MAPEDIT.1642 (fa42f680dd) moved the fortress cellars beside the guard room, which is why the patch grew; the rule is older. Count on world dbe85e8a: 81 patches in 51 places, 24463 points; the largest the dwarven halls of the Blue Mountains (9376), troll warrens (4415), goblin town (1951), Moria (1385). Cure: a room wholly below the land's storey marks no rock. Needs a bake (step 7s and its readers), so the bake AFTER 31 December's. To look at first: what the mountain places get instead of the rock. Not probed: which faces are missing at the dark holes. Details: storage/topics/bugfixing-1230/s2-bare-ground.md.

## Note 2026-12-31

31 Dec, replay without a bake (616 places): the plain rule cures the fortress (0 rock left) but lays grass, gravel or worn ground over goblin town, the troll warrens, the Blue Mountains halls and Moria, so it is not used. Decided by Bugfixing: a column over a buried room opens only within three cells of a room under the sky (fortress at most 2.4 cells; the mountain places mostly 7 to 17), farther out it stays rock. Branch fix/2459-bare-ground-1231, being built; for the bake after 31 December's.

## Note 2026-12-31

31 Dec: built on fix/2459-bare-ground-1231 @ 0e0d4848b0 for the bake after 31 December's. Replay over 616 places: the fortress patch is gone (944 points opened, 0 rock left), goblin town unchanged, 11330 points opened in 52 places; a cut line between open ground and rock in 11 places, worst by Vubur's Inn (50 points). 25 test modules and the frame_land smoke passed. Not verified: landing gate, bake, picture. Review 342 asked. When it is bundled, the merge needs the Fixes and Changelog lines; the commits carry only Refs.

## Independent review 2026-12-31 · 0e0d4848b0 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 0e0d4848b0
- verdict: land
- check: test_frame_land.py
- source: <storage>/topics/bugfixing-1230/review-342.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
