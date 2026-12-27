---
id: "FIX.1996"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Elevation never reduces terrain material, road, weather, zone, or light loop counts on any renderer"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "Compare the actual loop bounds at 0 and \u00b14.6 m and run tools/land_shader_size.py --gate"
deep_check: "Compile both land variants across renderer paths and verify the same terrain work below the origin"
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
