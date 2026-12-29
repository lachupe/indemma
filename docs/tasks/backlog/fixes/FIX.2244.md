---
id: "FIX.2244"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "House kit Rivendell"
verification: {"visual": "Fit new Rivendell parts to the visible neighbours and vineyard fronts. Preserve openings, intended finishes and home privacy."}
topic_plan: "self"
fast_check: "wall_kits_smoke"
deep_check: "Inspect both approaches after bake"
review: {"reviewer": "firsttown and highdistrict", "model": "Codex", "day": "2026-12-29", "sha": "90118e9c5861", "verdict": "land", "check": ["wall_kits_smoke"], "remaining": "Inspect 1.70m vineyard gates and northern fronts after bake.", "source": "storage/topics/rv-outdoor-28/town-high.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a"}
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
stage: "handed-over"
branch: "mapedit/rv-outdoor-28"
worktree: "mume3d-rv-outdoor-28"
stage_note: "NB10 merge 90118e9c58614a673068eb41730d3dea933a5b60. 167 Python tests plus landing gate. Inspect 1.70m vineyard gates and northern fronts after bake."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit Rivendell", "machine": "archalpha", "worktree": "mume3d-rv-outdoor-28", "branch": "mapedit/rv-outdoor-28", "started": "2026-12-29T02:17:18Z"}
---

# FIX.2244 — Replace legacy exterior panels around the Northern Last Homely Home
## Goal and scope

House kit chat, 29 December 2026. “Our main goal, main goal of the whole work is to remove wall kits. So, when handling some place, replace it. Am I right, or are any issues with it?”
“Long rooms also is somewhat complicated, but solves other problems.”

Fit new Rivendell parts to the visible neighbours and vineyard fronts. Preserve openings, intended finishes and home privacy.

## Acceptance

- Fit new Rivendell parts to the visible neighbours and vineyard fronts. Preserve openings, intended finishes and home privacy.

## Validation

Capture rooms: 105222, 110120, 110154, 101332, 101333, 101334
Run wall_kits_smoke. Inspect the installed approaches with the new bake.

## Decisions and evidence

House kit work from chat. Intake remains with Hardening. See storage/topics/rv-outdoor-28/wallsource.md and queue.
> the housess all over the place still use OLD kits. I'd say make them ALL use new kit. We have the same problem as with all the buildings outside before. RETIRE ALL OLD KITS, i guess

## Handoff / resume

Initial implementation on fix/rv-faces-29.

## Independent review 2026-12-29 · 90118e9c5861 · firsttown and highdistrict

- reviewer: firsttown and highdistrict
- model: Codex
- day: 2026-12-29
- sha: 90118e9c5861
- verdict: land
- check: wall_kits_smoke
- remaining: Inspect 1.70m vineyard gates and northern fronts after bake.
- source: storage/topics/rv-outdoor-28/town-high.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a
