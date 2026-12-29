---
id: "MAPEDIT.1587"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "House kit Rivendell"
verification: {"visual": "Inspect 104152 to 104122, 8002 to 7999, 8044 to 8003 and reverse routes for supported climbs"}
topic_plan: "self"
fast_check: "kit_stair_smoke"
deep_check: "Inspect approaches after bake"
review: {"reviewer": "grade-first and grade-fresh", "model": "Codex", "day": "2026-12-29", "sha": "90118e9c5861", "verdict": "land", "check": ["kit_stair_smoke"], "remaining": "Inspect 6 approaches after bake. Stacked-only probe flags 104152 up, town rules and planner pass.", "source": "storage/topics/rv-outdoor-28/grade-fresh.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a"}
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
stage: "handed-over"
branch: "mapedit/rv-outdoor-28"
worktree: "mume3d-rv-outdoor-28"
stage_note: "NB10 merge 90118e9c58614a673068eb41730d3dea933a5b60. 167 Python tests plus landing gate. Inspect 6 approaches after bake. Stacked-only probe flags 104152 up, town rules and planner pass."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit Rivendell", "machine": "archalpha", "worktree": "mume3d-rv-outdoor-28", "branch": "mapedit/rv-outdoor-28", "started": "2026-12-28T22:01:56Z"}
---

# MAPEDIT.1587 — Rivendell — fit the Bruinen terrace stair and two pine climbs beside the paths

## Request

Request: Keep going on the three outdoor stair connections in Rivendell, please. Can we still get them into tomorrow's bake?
Rooms / stable keys: 104152 to 104122 above the Bruinen, 8002 to 7999 and 8044 to 8003 in the pine forest.
Expected result: Follow ADR 0586 and the room words. Keep the two pine slopes and the narrow white terrace stair readable from either end. Maintain the west home door and all neighbour exits.

## Acceptance
- Compare the actual pending bake inputs with the census. Keep existing side-by-side paths where correct.
- Separate unsupported stacked ways without breaking the house or hillside.

## Validation
Capture rooms: 104152, 104122, 8002, 7999, 8044, 8003 after bake. Check geometry, reverse paths and approaches before handover.

## Edit and acceptance
Work in space:rivendell-2 on the combined stair tip. Evidence in storage/topics/rv-outdoor-28. Preserve the earlier handover.

## Independent review 2026-12-28 · 838ee67b76b5 · ledgefirst, ledgefresh28b and benchfresh

- reviewer: ledgefirst, ledgefresh28b and benchfresh
- model: Codex
- day: 2026-12-28
- sha: 838ee67b76b5
- verdict: land
- check: kit_stair_smoke
- remaining: Inspect both approaches to three routes, stair finish, rail and west home door after bake. Stacked-only probe flags 104152 up, town rules pass.
- source: storage/topics/rv-outdoor-28/first.md, fresh.md and bench.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a

## Independent review 2026-12-29 · 90118e9c5861 · grade-first and grade-fresh

- reviewer: grade-first and grade-fresh
- model: Codex
- day: 2026-12-29
- sha: 90118e9c5861
- verdict: land
- check: kit_stair_smoke
- remaining: Inspect 6 approaches after bake. Stacked-only probe flags 104152 up, town rules and planner pass.
- source: storage/topics/rv-outdoor-28/grade-fresh.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a
