---
id: "FIX.2239"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House kit Rivendell"
verification: {"visual": "Root treads sit in the drawn slope from either side. Keep the route and exits intact."}
topic_plan: "self"
fast_check: "way_placement_smoke"
deep_check: "Inspect both approaches on the installed hillside"
review: {"reviewer": "roots-first and roots-fresh", "model": "Codex", "day": "2026-12-29", "sha": "90118e9c5861", "verdict": "land", "check": ["way_placement_smoke"], "remaining": "Check 8044 pine steps rising to 8003 after bake.", "source": "storage/topics/rv-outdoor-28/roots-fresh.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a"}
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
stage: "handed-over"
branch: "mapedit/rv-outdoor-28"
worktree: "mume3d-rv-outdoor-28"
stage_note: "NB10 merge 90118e9c58614a673068eb41730d3dea933a5b60. 167 Python tests plus landing gate. Check 8044 pine steps rising to 8003 after bake."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit Rivendell", "machine": "archalpha", "worktree": "mume3d-rv-outdoor-28", "branch": "mapedit/rv-outdoor-28", "started": "2026-12-29T02:17:12Z"}
---

# FIX.2239 — Rivendell pine trail lacks the root steps between 8044 and 8003
## Goal and scope

Request from House kit chat, 28 December 2026. “Keep going on the three outdoor stair connections in Rivendell, please. Can we still get them into tomorrow's bake?”
Outcome. Make the steep root steps between 8044 and 8003 visible on their hillside. Retain the existing exits, arrow cues and travel.
Depends on MAPEDIT.1587 for the installed hillside check. Respect ADR 0586.
Fact and owner. way.mouth in src/runtime/rooms/way_mouth.gd opening remains unchanged.

## Acceptance

- Draw roots across the trail only where the text describes root steps. No duplicate geometry or floating ends.
- Preserve all other paths and both directions of travel.

## Validation

Capture rooms: 8044, 8003
Check way_placement_smoke and inspect both approaches after bake.

## Decisions and evidence

Read data/map/rooms/008.txt. Both ends describe roots and branches as steps. The slope renders no treads. See storage/topics/rv-outdoor-28/roots.md.

## Handoff / resume

First pass on the trail dressing. No separate bake.

## Independent review 2026-12-29 · 90118e9c5861 · roots-first and roots-fresh

- reviewer: roots-first and roots-fresh
- model: Codex
- day: 2026-12-29
- sha: 90118e9c5861
- verdict: land
- check: way_placement_smoke
- remaining: Check 8044 pine steps rising to 8003 after bake.
- source: storage/topics/rv-outdoor-28/roots-fresh.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a
