# ThinkPad slow session, 2026-10-24 01:21-01:27 (the user: "awfully slow, on almost all setting set to min")

Settings (renderer.cfg): Mobile on Intel Graphics (ARL), 30 fps cap, render scale 1.0, shadows off, land_detail low,
land_mesh 1, but tree_detail "full" (not lowered).
- Start: 91 s to settled (loading 85 s, first frame 9.2 s); 777 pipelines compiled cold (the imports of 01:10-01:15
  refreshed models, so the pipeline cache was cold); 32 frames over 100 ms at start, worst 1505 ms.
- Play: 1495 long frames logged. At rest: median 55 ms (about 18 fps), p90 916 ms. 98 frames over 500 ms, 95% of their
  time in the "draw" phase (render/GPU wait, not scripts), in runs of consecutive frames (e.g. frames 5811-5825+), which
  looks like pipeline compiles or GPU stalls rather than room building.
- Script work summed over the long frames (noted, ms): room.build 14134, room.sides 4024, crowd 3750, land 3735,
  explorer 3334, room.dressing 3129, cover 2624, room.ground 2388.
Files here: frames.jsonl + frames.1.jsonl (the long-frame log), startup.jsonl, godot logs, play.log, renderer.cfg.
Not overlapping any import (the last import ended 01:15).
