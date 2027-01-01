---
id: "FEAT.925"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Cave systems study"
verification: {"scenario": "No changed cave gains a census fault; neighbours, doors, stairs and hidden ways keep their place", "visual": "About 12 rooms, map view and low view, one or two a connection type"}
worker_size: "large"
topic_plan: "self"
fast_check: "tests of the size layer and the cave shell on made-up caves"
deep_check: "every changed cave built in memory before and after, hidden patches included: the cave shell census finds no new fault"
implementers: ["54e154a7-3081-5c03-b42b-fff125ad7225", "Cave systems study", "mume-08"]
stage: "handed-over"
branch: "feat/cavern-sizes-1231@4442876b74"
worktree: "mume3d-cavern-sizes"
stage_note: "ready for coordinator, needs a bake, lands together with FIX.2246"
assignment: {"session": "54e154a7-3081-5c03-b42b-fff125ad7225", "name": "Cave systems study", "machine": "archalpha", "worktree": "mume3d-cavern-sizes", "branch": "feat/cavern-sizes-1231@4442876b74", "started": "2027-01-01T00:06:38Z"}
---

# FEAT.925 — Caverns at the size their words give: higher roofs, wider halls, every connection sound

## Goal and scope

Request: The user, 2026-12-30: "One general remark about caves I think they are too small. Too narrow. Most of the time." 2026-12-31: "Yes, please, prepare a plan to make caverns bigger. Be careful in places, where caves and caverns connect to the other rooms etc"; on the plan: "Start building". Plan: indemma-knowledge proposals/cave-sizes-2026-12-31/PLAN.md. Tunnels, Moria and halls set by hand stay as they are.
Outcome: 111 halls and caverns whose room texts call them great get the roof and width their words give. Moria, the halls set by hand, five guessed halls and all tunnels are left out.
Constraints: ADR 0190 (one hall, one roof), 0091, 0479, 0504 (hidden ways stay hidden).
Fact and owner: new: data/world/readings/cave_sizes.json, written from the reading, read by tools/readings_ceilings.py (roofs) and bake/cave_shell/space.py (width).

## Acceptance

- The halls of data/world/readings/cave_sizes.json have the roof written there, and the wide ones fill their cell (15 of 16 units).
- No cave gains an open edge, a blocked way, an uncut exit or a hole in a roof against the bake before.
- Tunnels keep their width and height, and a hall's way into a tunnel is as wide as it was.
- No stair up ends in mid-air under a raised roof.
- The user has looked at the finished pictures of the rooms named under Pictures.

## Validation

test_cave_way_widths.py, test_readings_ceilings.py; every changed cave built in memory before and after, hidden patches included (knowledge repository, readings/caves-size-2026-12-30/before_after.py); pictures of the rooms below.

## Pictures

Capture rooms: 16511 116772 119235 115848 118889 115435 8104 118902 112148 117193 552 116201

## State 2026-12-31 evening

Branch feat/cavern-sizes-1231 @ 871cf2b77a. Done: 50 roofs, 72 halls filling their cell, 15 growth specs (tools/place_by_hand/cavern-*.json, not applied yet). Waits for package bake1231b (Godot slot held): place_by_hand apply and check, census of the 42 newly widened halls (knowledge repository before_after.py), then found refresh, review, pictures, quick_gate, hand-over for the NEXT bake. Waits for fix/cave-shell-c-1231: the roofs over a stair up and the halls 16516 16520 115826 115797 111477 107351 115135. Small census findings to look at in the pictures: 105915 119213 109661 109703 rim_step +1..3, 116570 seams 3, 552 and 18784 seams, 116211 lid_hole 3 lines, 119235 one shard.

## State 2026-12-31 18:00

Branch feat/cavern-sizes-1231 @ 532b47bd51. 48 roofs, 69 halls filling their cell, 12 halls grown (tools/place_by_hand/caverns-20261231.json, applied). Independent review done (storage/readings/feat925-review.md): roof heights, one roof a hall and four weak readings fixed after it; the mouths of about 15 ways out of a wide hall are up to 2.5 wider, kept knowingly. Census of all changed caves, hidden patches included, with the grown layout: no new open edge to the void, no blocked way, exit or stair; about 20 rooms with a few more rim steps, shards or seams: 16511 119472 123133 116205 105915 119211 119213 109745 109661 109703 116570 112398 552 18784 18785 116211 5811 2094 60213 119235 16441 107995. Needs a bake: the next planned one; the package refreshes found.json. Pictures and the user's look after that bake. Open for a second round after fix/cave-shell-c-1231: roofs over a stair up, 16516 16520 115826 115797 111477 107351 115135.

## Gap over the ways repaired 2027-01-01

Repaired and measured (2027-01-01): over a way from a high cave into a built room the gap beside the face above the built ceiling (4.5) is closed in mesh.jambs(). Ships with the next bake that takes this branch. 88 ways in all caves had it, 3 into halls of this ticket (119191, 5825, 116211), over half in Moria. Of 19 ways measured in built meshes before and after, 18 show no line through from 2 to 7 units off; 34323 keeps 17 of 21680 right under its roof. No way newly blocked. Four ways block a straight walk before and after alike, not looked into: 101339, 119143, 34438, 37333. Test: test_no_gap_shows_over_a_way_from_a_high_hall_into_a_built_room. Wishes for a later round, not in this bake: Warrens wants the Arena 6867 32 wide (6867 at (351.5,-45.5) 2x2, Crusher 6868 at (352,-44), stair 109443 at (352,-44.5,-1) 1x2; study in indemma-knowledge proposals/warrens/study/README.md); Ancient Broken Road wants 118889 40 wide across the fissure, which needs more cells with all four neighbours kept.
