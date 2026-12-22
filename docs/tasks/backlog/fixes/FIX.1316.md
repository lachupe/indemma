---
id: "FIX.1316"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "No terrain instance above ground by more than 0.001 or buried by more than 1.6", "scenario": "The terrain_smoke hill passes after a fresh load and a cache reload"}
topic_plan: "self"
fast_check: "Run terrain_smoke.check_relief and measure grass against DrawnGround.in_room"
deep_check: "Compare fresh and cached dressing on the Eregion hill and check neighbouring joins"
landed: "5073164f7041 2026-12-20"
implementers: ["01a29441-bbf4-7c72-bbb1-c6cbe8893473", "Grass footing"]
review: {"reviewer": "Orga reviewer subsession 2026-12-22 (Claude)", "model": "claude-opus-5-6", "day": "2026-12-22", "sha": "5073164f70", "verdict": "land", "check": ["terrain_smoke"], "source": "<storage>/orga-audit-1221/review-30.md", "landed": "5073164f7041 2026-12-20", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
---

# FIX.1316 — Hill grass floats above the drawn ground in terrain_smoke after win1300-1220
## Goal and scope

The user on 2026-12-20 in the forced bake chat, after the floating grass report, said “Well, land it and fix the issue separately” and “Let the bake and the process continue”.

Correct grass placement on hills. The user accepted this failure for win1300-1220 only. Preserve the existing terrain check and tolerances.

DressingPlan.settle places the grass. DrawnGround.in_room reads the surface. The facts registry currently names neither file. Trace the placement through stored rows and live rendering before assigning the cause.

## Acceptance

- Terrain_grass_leafs stands on the drawn slope in the Eregion hill selected by terrain_smoke.check_relief.
- No terrain instance in that check floats above the existing 0.001 tolerance or sinks past the existing burial bound.
- The same position remains grounded after loading cached dressing.

## Validation

Compare BatchPoses.of origins to DrawnGround.in_room with the same map, cold and cached. Run terrain_smoke and check the hill and its neighbours.

## Decisions and evidence

The post-bake gate on 61ce8b4fde passed seven of eight Godot tests. Only terrain_smoke failed. Diagnostic job grass-leafs-map reproduced a pose at (5.125, 0.296875, 1.765625) over ground reported as 0.293. Check placement and transform precision before deciding the fix. See <storage>/jobs/grass-leafs-map.log.

## Handoff / resume

2026-12-20 CET. Reproduced on 61ce8b4fde. Separate repair pending. Trace the first divergence from the drawn surface.

## Independent review 2026-12-22 · 5073164f70 · Orga reviewer subsession 2026-12-22 (Claude)

- reviewer: Orga reviewer subsession 2026-12-22 (Claude)
- model: claude-opus-5-6
- day: 2026-12-22
- sha: 5073164f70
- verdict: land
- check: terrain_smoke
- source: <storage>/orga-audit-1221/review-30.md
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
