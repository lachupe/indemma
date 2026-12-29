---
id: "MAPEDIT.1636"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Tharbad reshaping"
verification: {"visual": "Offset the crossing east per Plank-study.png, with 10 m of 1.8 m boards on muddy banks across 8 m of water, open east tracks and narrow northern approach above the lane."}
topic_plan: "self"
fast_check: "Compare solved layout, water and route geometry"
deep_check: "Inspect full approaches after package bake"
implementers: ["01a2bf6d-8c74-79d2-83a6-f602c358202f", "Tharbad reshaping"]
stage: "in-progress"
branch: "mapedit/tharbad-plank-29"
worktree: "mume3d-tharbad-plank-29"
assignment: {"session": "01a2bf6d-8c74-79d2-83a6-f602c358202f", "name": "Tharbad reshaping", "machine": "archalpha", "worktree": "mume3d-tharbad-plank-29", "branch": "mapedit/tharbad-plank-29", "started": "2026-12-29T13:53:10Z"}
---

# MAPEDIT.1636 — Tharbad short eastern planks and lower channel

## Request

“May be the planks bridge is much narrower. May be it is closer to the east side of the room, because it is at the buildings. and may be it may also be shorter?” Approved 29 December 2026, “Ok, lets go with this concept!”

## Acceptance

- Offset the crossing east per Plank-study.png, with 10 m of 1.8 m boards on muddy banks across 8 m of water, open east tracks and narrow northern approach above the lane.

## Validation

Capture rooms: 11526 11527 11573 11575 11592 11590

Inspect both approaches and all turns after bake. Compare the approved drawing and solved rectangles in storage/topics/tharbad-29. Undo by reverting this follow-up.
