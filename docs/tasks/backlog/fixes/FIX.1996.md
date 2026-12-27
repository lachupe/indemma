---
id: "FIX.1996"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"
verification: {"scenario": "Elevation never reduces terrain material, road, weather, zone, or light loop counts on any renderer"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "Compare the actual loop bounds at 0 and \u00b14.6 m and run tools/land_shader_size.py --gate"
deep_check: "Compile both land variants across renderer paths and verify the same terrain work below the origin"
review: {"reviewer": "Independent Claude Opus terrain reviewer 376e0379", "model": "Claude Opus 5.6 high", "day": "2026-12-27", "sha": "227595debf", "verdict": "land", "check": ["test_land_shader.py"], "measured": "13 loops x 2 shaders x 3 renderers, 78 old-bound failures, 0 after. Mesa Mobile 5757 of 6000.", "source": "storage/perf/shader-resume-1227/terrain-review.md", "topic": {}, "recorded_by": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"}
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "cedd6936-32dd-4912-8e86-f749bd11cf5c", "prclaude fixer FIX.1996", "worker-fixer-FIX.1996-652ca32a"]
stage: "handed-over"
branch: "fix/terrain-loop-1227@f0662dc94a"
worktree: "mume3d-terrain-loop-1227"
stage_note: "Terrain correction and approved coverage slice. Gate 5/5 passed in 129 s on joint tip. Coordinator request 1de37a994b73. Clean Git merge with afe17b05de including two new cave rows. Package to check combined result."
assignment: {"session": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "name": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "machine": "archalpha", "worktree": "mume3d-terrain-loop-1227", "branch": "fix/terrain-loop-1227@f0662dc94a", "started": "2026-12-27T01:44:06Z"}
---

# FIX.1996 — Keep terrain shader loop counts independent of player elevation
## Goal and scope

The user requested a shader review on 2026-12-27 and said “When some big findings happen - don't hesitate, build, land”. Keep the accepted land appearance and instruction limit (ADR 0553). The shader owns loop bounds. GroundCover owns the height used for snow. No change to world data.

## Acceptance

- The same inputs to land and land_lit give identical material, road, zone, light and weather loop bounds at, above and below the origin. A storey down must still evaluate both road candidates.
- Preserve dynamic bounds where required for compiler size. Mobile must stay within 6000 instructions and Compatibility must still compile.

## Validation

Compare actual preprocessed bounds with signed elevations, tests/test_land_shader.py and tools/land_shader_size.py --gate. Include shader compile checks in the landing gate.

## Decisions and evidence

At 7f21d64c93 ground_cover.gd publishes the signed height from the current cell relative to the window origin plus the floor offset. At -4.6 m the old KEEP_LOOP yields -4. This shortens 13 loops even though their sample counts have no relation to player height. No player capture yet.

## Handoff / resume

2026-12-27. Branch fix/terrain-loop-1227. Check the compiler size before handover.

## Independent review 2026-12-27 · 227595debf · Independent Claude Opus terrain reviewer 376e0379

- reviewer: Independent Claude Opus terrain reviewer 376e0379
- model: Claude Opus 5.6 high
- day: 2026-12-27
- sha: 227595debf
- verdict: land
- check: test_land_shader.py
- measured: 13 loops x 2 shaders x 3 renderers, 78 old-bound failures, 0 after. Mesa Mobile 5757 of 6000.
- source: storage/perf/shader-resume-1227/terrain-review.md
- recorded_by: 01a2b4c5-aa10-7630-bc22-aa529cc8c9ac
