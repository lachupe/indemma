---
id: "MAPEDIT.1599"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "House kit Rivendell"
verification: {"visual": "Restore the west threshold from 104131 to 119764. Avoid the rejected rock hill, stray world model and any overlaps. Keep the chamber hewn, the balcony white, and preserve the original exits."}
topic_plan: "self"
fast_check: "way_placement_smoke"
deep_check: "Inspect both approaches after bake"
stage: "in-progress"
branch: "fix/rv-overlook-29"
worktree: "mume3d-rv-overlook-29"
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit Rivendell", "machine": "archalpha", "worktree": "mume3d-rv-overlook-29", "branch": "fix/rv-overlook-29", "started": "2026-12-29T09:07:37Z"}
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
review: {"reviewer": "fallsfirst and pinehigh", "model": "Codex", "day": "2026-12-29", "sha": "f4a70705efa7", "verdict": "land", "check": ["way_placement_smoke"], "remaining": "Verify white outside, hewn interior and door sidedness, no stray world model beside Bridge Overlook.", "source": "storage/topics/rv-outdoor-28/pinehigh.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a"}
---

# MAPEDIT.1599 — Reconnect the Chamber of Secrets at the Bridge Overlook

## Goal and scope

House kit chat, 29 December 2026. “Fix the bridge above, fix the old wall use, fix missing buildings on some lanes and continuity of the long rooms, and placement of the connected rooms on long rooms sides.” “Our main goal, main goal of the whole work is to remove wall kits. So, when handling some place, replace it. Am I right, or are any issues with it?”
“Long rooms also is somewhat complicated, but solves other problems.”

Restore the west threshold from 104131 to 119764. Avoid the rejected rock hill, stray world model and any overlaps. Keep the chamber hewn, the balcony white, and preserve the original exits.

## Acceptance

- Restore the west threshold from 104131 to 119764. Avoid the rejected rock hill, stray world model and any overlaps. Keep the chamber hewn, the balcony white, and preserve the original exits.

## Validation

Capture rooms: 104131, 119764
Run way_placement_smoke. Inspect the installed approaches with the new bake.

## Decisions and evidence

House kit work from chat. Intake remains with Hardening. See storage/topics/rv-outdoor-28/wallsource.md and queue.


## Handoff / resume

Initial implementation on fix/rv-overlook-29.

## Independent review 2026-12-29 · f4a70705efa7 · fallsfirst and pinehigh

- reviewer: fallsfirst and pinehigh
- model: Codex
- day: 2026-12-29
- sha: f4a70705efa7
- verdict: land
- check: way_placement_smoke
- remaining: Verify white outside, hewn interior and door sidedness, no stray world model beside Bridge Overlook.
- source: storage/topics/rv-outdoor-28/pinehigh.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a
