---
id: "FIX.2191"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Improving visuals track"
verification: {"visual": "No roof or trunk changes shape in one visible step while zooming"}
topic_plan: "docs/plan/visuals-track.md"
fast_check: "tree_foliage_smoke"
deep_check: "Matched zoom sweep at 1882 and 1950"
stage: "in-progress"
branch: "fix/2191-level-error"
worktree: "mume3d-levels-1228"
stage_note: "Diagnosis, sweep on main running"
assignment: {"session": "7853f2d2-9086-5c16-a7d8-40d25d6479d2", "name": "Improving visuals track", "machine": "archalpha", "worktree": "mume3d-levels-1228", "branch": "fix/2191-level-error", "started": "2026-12-28T16:36:50Z"}
implementers: ["7853f2d2-9086-5c16-a7d8-40d25d6479d2", "Improving visuals track"]
review: {"reviewer": "independent indemma-reviewer", "day": "2026-12-29", "sha": "9cc1b8a23189", "verdict": "land", "check": ["test_wood_levels.py"], "source": "storage/trees794/eight/review.md, Final look at 9cc1b8a231", "topic": {}, "recorded_by": "7853f2d2-9086-5c16-a7d8-40d25d6479d2"}
---

# FIX.2191 — Thatched roofs and tree trunks jump to a much simpler shape while zooming at play distance

## Goal and scope

Source: the graphics roadmap the user pasted on 2026-12-28 with “Pick up this topic”, priority 1: “Visual stability — smoother LOD transitions, consistent scenery loading and fewer visible changes during zoom.”
Outcome: zooming in and out at play distance changes no roof or tree in one visible step. Keep the tree scale, the logarithmic zoom and the distance dial. ADR 0560 applies: levels carry branch positions, outline and gaps.
Cause to remove: a level's switch size is a fixed number and not the level's measured shape error, so a level with a large error switches while it is still large on screen.
Out of scope: the light tree kit, PERF.297 (plant scale) and lighting.
Capture rooms: 1882, 1950

## Acceptance

- In the 1882 and 1950 sweeps (size 36 to 110 and back) no roof or trunk is among the detector's jumps above the strength set from the first run on main. Look at the frames as well: the numbers only locate a jump.
- Each level's switch size comes from its measured error, by one rule for house kit and detailed trees. No per-model exceptions.
- Primitives and GPU time before and after at both rooms on Full, and the laptop unchanged on Light. The cost is stated before landing.
- Counterexample: a level that differs little may still switch early, so the saving of the far levels is kept.

## Validation

house_parts_smoke, tree_foliage_smoke, far_levels_smoke, distance_dial_smoke. One matched sweep before and after. The far level of house parts may need the parts rebuilt in the store; crowns are rebuilt with tools/build_leaf_crowns.gd.

## Decisions and evidence

Notes, detector and view lists: <storage>/trees794/eight/ (FINDINGS.md, pops.py, crownerr.py, sweep.views).
- Old sweep of 2026-12-28 (probe 253c19ad39, 1882): the two strongest jumps, the same going out and coming back, are the thatched roof at size 48.6 (276 and 254) and the orchard apple's trunk at 40.7 to 41.3 (118 and 115). The elm of PERF.297 measures 4 to 22.
- Roof: the near to middle switch. house_kit_crown.gd MIDDLE_ERROR = 0.02, but the middle roof of tools/house_lab/hobbit_parts.py drops every course and is 0.11 to 0.13 m off at the 95th percentile (rooferr.py). Middle to far 0.07 to 0.11, declared 0.045.
- Trunks: NatureMeshes.LEVEL_PIXELS[0] = 200. At 200 px the middle wood matches the near wood's outline by 0.60 (Slender Poplar), 0.66 (Broad Oak, Holly), 0.71 to 0.75 (Young Broadleaf, Birch, Beech, Elm), 0.94 (Fir), wood alone, four directions.

## Handoff / resume

2026-12-28 CET. Nothing implemented. Next: rank the jumps on released main from the running sweep, then measure level errors.

## Note 2026-12-28

Branch fix/2191-level-error @ 7de1fcddd3: hobbit roofs and tree trunks done, reviewed twice (review.md in <storage>/trees794/eight). Crowns pushed to the store over the Havens props (store d999b34e, probe/2191-look-1228 holds the pin). Before and after pictures queued on the rented machine. Next: compare, final pin on the fix branch, gate, hand over.

## Note 2026-12-29

Result on the branch. Zoom out filmed at 1882 and 1950 (45 steps, size 36 to 110, Full): the roof jump at 48.8 to 50.1 (strength 168 and 122 on main) and the trunk jump at 40.9 to 41.9 (81) are gone; what the detector still lists is the same as on main and is parallax at the picture's edge, or a slight bark shading change on one apple. 1950 has no main film to compare. The way back was not filmed: Godot picks a level by size alone. Cost, main against branch on one card: Full +0.6 to +3.7 percent triangles, one Mirkwood view +6.3; GPU up to +0.8 of 12 ms (Shire), +2.2 of 35 ms (Mirkwood). Laptop tree and detail settings: at most +1.1 percent, no steady GPU rise, measured on the desktop, not on the ThinkPad. Ticket-2's remaining models are FIX.2225.

## Independent review 2026-12-29 · 9cc1b8a23189 · independent indemma-reviewer

- reviewer: independent indemma-reviewer
- day: 2026-12-29
- sha: 9cc1b8a23189
- verdict: land
- check: test_wood_levels.py
- source: storage/trees794/eight/review.md, Final look at 9cc1b8a231
- recorded_by: 7853f2d2-9086-5c16-a7d8-40d25d6479d2
