---
id: "FIX.2245"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "House kit Rivendell"
verification: {"visual": "Replace remaining legacy walls on this yard and its buildings. Preserve interior finishes and existing doors."}
topic_plan: "self"
fast_check: "wall_kits_smoke"
deep_check: "Inspect both approaches after bake"
review: {"reviewer": "firsttown and highdistrict", "model": "Codex", "day": "2026-12-29", "sha": "90118e9c5861", "verdict": "land", "check": ["wall_kits_smoke"], "remaining": "Inspect mansion stone and timber lining and existing Fornost portals after bake.", "source": "storage/topics/rv-outdoor-28/town-high.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a"}
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
stage: "handed-over"
branch: "mapedit/rv-outdoor-28"
worktree: "mume3d-rv-outdoor-28"
stage_note: "NB10 merge 90118e9c58614a673068eb41730d3dea933a5b60. 167 Python tests plus landing gate. Inspect mansion stone and timber lining and existing Fornost portals after bake."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit Rivendell", "machine": "archalpha", "worktree": "mume3d-rv-outdoor-28", "branch": "mapedit/rv-outdoor-28", "started": "2026-12-29T02:17:24Z"}
---

# FIX.2245 — Use Tharbad house parts in the Inner Yard instance
## Goal and scope

House kit chat, 29 December 2026. “Our main goal, main goal of the whole work is to remove wall kits. So, when handling some place, replace it. Am I right, or are any issues with it?”
“Long rooms also is somewhat complicated, but solves other problems.”

Replace remaining legacy walls on this yard and its buildings. Preserve interior finishes and existing doors.

## Acceptance

- Replace remaining legacy walls on this yard and its buildings. Preserve interior finishes and existing doors.

## Validation

Capture rooms: 11567, 11568, 11569, 11570, 11571, 11572
Run wall_kits_smoke. Inspect the installed approaches with the new bake.

## Decisions and evidence

House kit work from chat. Intake remains with Hardening. See storage/topics/rv-outdoor-28/wallsource.md and queue.
> Why are we still using the old wall kit?

## Handoff / resume

Initial implementation on fix/th-yard-29.

## Independent review 2026-12-29 · 90118e9c5861 · firsttown and highdistrict

- reviewer: firsttown and highdistrict
- model: Codex
- day: 2026-12-29
- sha: 90118e9c5861
- verdict: land
- check: wall_kits_smoke
- remaining: Inspect mansion stone and timber lining and existing Fornost portals after bake.
- source: storage/topics/rv-outdoor-28/town-high.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a
