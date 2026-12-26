---
id: "FEAT.767"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "Graphics"
verification: {"visual": "Bree thatch roofs at 117089 and 117078 show laid courses and uneven wear with no hard rectangles; farm thatch at 11008 and 2390 unchanged"}
topic_plan: "docs/plan/bree-finish.md"
fast_check: "house_roof_detail_smoke"
deep_check: "quick_gate --landing"
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "day": "2026-12-25", "sha": "1ea7f90b8e", "verdict": "land", "check": ["house_roof_detail_smoke"], "source": "<storage>/topics/thatch-767/review.md, Second review", "topic": {}, "recorded_by": "79917765-c8e9-44ab-adaa-a9dacae0def8"}
implementers: ["79917765-c8e9-44ab-adaa-a9dacae0def8", "Graphics"]
stage: "handed-over"
branch: "feat/thatch-roofs-767-1224"
worktree: "mume3d-thatch767"
assignment: {"session": "79917765-c8e9-44ab-adaa-a9dacae0def8", "name": "Graphics", "machine": "archalpha", "worktree": "mume3d-thatch767", "branch": "feat/thatch-roofs-767-1224", "started": "2026-12-25T12:42:05Z"}
---

# FEAT.767 — Bree's thatch roofs read as straw from playing height: courses, bundles and wear instead of one flat sheet with hard patches
## Goal and scope

Request: the user, 2026-12-24, on "may I start with the thatch roofs?": "Yes, align with house kit session".
Outcome: from playing height Bree's thatch shows laid courses, bundles and wear, and no hard rectangles. Shape, colour and polygons stay.
Depends on: land/housekit-1224 (tonight's bake package).
Constraints: House kit, 2026-12-24: the farms' own thatch (home_thatch, 11009 and 2389) must not change its look; the switch is one value per
material in data/house_kit/materials.json; the noise change is its own commit; the cost on the low preset is measured.

Fact and owner: no new fact; the look is data/house_kit/materials.json `course_height`, drawn by house_relief.gdshaderinc.

## Acceptance

- At 117089 and 117078, seen from playing height at noon, the roofs show courses and uneven wear, and no hard-edged rectangles.
- Shingle, slate and tile roofs change only in the pattern of their weathering.
- 11009 before and after: the farm's thatch looks the same.
- The low preset's frame cost in Bree is measured before and after.

## Validation

- Smoke house_roof_detail_smoke.
- Pictures before and after of 117089, 117078 and 11009 (from yards 11008 and 2390).

Capture rooms: 117089, 117078, 11008, 2390

## Decisions and evidence

- The rectangles were first blamed on the straw picture's repeat; they are breaks in the weathering noise at its cell edges (the hash, a sine
  times 43758, probably rounds differently for one corner seen from two cells). To be confirmed by the pictures after the change.
- The thatch row is also worn by 47 plot houses outside Bree; they change with it.

## Handoff / resume

Updated: 2026-12-24, 21:00 CET
Commit: feat/thatch-roofs-767-1224 @ 8af4df4f59
Implemented: exact integer hash; laid courses for the materials thatch and thatch_comb.
Validation: a flat preview only; trial pictures are queued.
Next action: docs/plan/bree-finish.md, "The roofs".
Blockers / unverified: 11009 only after tonight's bake.

## Note 2026-12-25

feat/thatch-roofs-767-1224: main merged; cost, pictures and smoke of the cheaper version ordered on the rented machine

## Note 2026-12-25

2026-12-25: the cost figures of 2026-12-24 (about 1 ms) and of the first run of 12-25 are invalid: the probe's --alt-shader also replaced the ground's shader (blank cobbles in its alt pictures). A run that swaps only the house shaders is ordered; the farm is now pictured from its yard, 11008.

## Note 2026-12-25, 02:45

Cost with only the house shaders swapped (rented machine, steady-clock medians of 5 to 8 pairs): laptop preset 117089 -2.2 %, 117078 +1.0 %
(0.03 ms), 11008 +0.1 %; full preset -3.1 %, -4.3 %, 0.0 %. The new roofs cost nothing measurable more. Pictures of 117078 show the courses;
storage/topics/thatch-767/cost-pics.png. 11008 (a tile roof, at night) is unchanged.
`home_thatch` is not on main yet: it comes with land/housekit-next-1225. It has no `course_height`, so it gets no courses, only the new
weathering noise. That branch conflicts with this one in house_kit_crown.gd and house_relief.gdshaderinc (both add beside the other).
Next action: after land/housekit-next-1225 is on main, merge main, picture 11009 and 2389 before and after, gate, PLEASE LAND (no bake).

## Independent review 2026-12-25 · 1ea7f90b8e · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- day: 2026-12-25
- sha: 1ea7f90b8e
- verdict: land
- check: house_roof_detail_smoke
- source: <storage>/topics/thatch-767/review.md, Second review
- recorded_by: 79917765-c8e9-44ab-adaa-a9dacae0def8

## Note 2026-12-25

Farm roofs compared from outside in daylight (#hour 13) on main @ 2c724ad95f vs feat/thatch-roofs-767-1224 @ 1ea7f90b8e from yards 11008 (farm 11009) and 2390 (farm 2389): visually identical (mean pixel diff 0.16-0.37/255 across the whole frame, no courses on home_thatch). Gate PASSED in 58 s (4/4 Godot smokes, 18/18 Python modules, 0 cached).

## Graphics combined integration, 2026-12-26

The approved straw and comb rows from 1ea7f90b8e and house detail both touched the same material fields. Combined on feat/house-detail-tiers-1225 @ 176d56adf0 with the 0.8 course height and the High eave moss. Fresh independent checks batchcheck and batchfinal both LAND, naming house_roof_detail_smoke and graphics_settings_smoke. Await the combined gate.

## Graphics detail and thatch awaiting bake, 26 Dec

Graphics slice fixed on feat/house-detail-tiers-1225 @ e87673580b, containing feat/thatch-roofs-767-1224. Reviewed against current small ashlar. Landing gate passed all 7 engine checks and 19 Python modules. Handed over by board request 6848af7932a9, package bake pending. This does not close the wider House Kit work.
