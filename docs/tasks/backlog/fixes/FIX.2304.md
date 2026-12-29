---
id: "FIX.2304"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "House kit Rivendell"
verification: {"scenario": "Show the stacked stair supports below the distant observatory from 7996, swap to real arches near the bridge and leave other rooms, room reach, stair clearance and cutaways unchanged."}
topic_plan: "self"
fast_check: "elven_lids_map_smoke"
deep_check: "Compare arch from the valley and bridge after bake"
review: {"reviewer": "galleryreview and galleryhigh", "model": "Codex", "day": "2026-12-29", "sha": "b3040224521e", "verdict": "land", "check": ["elven_lids_map_smoke"], "remaining": "Check the valley and bridge transition after combined import and bake.", "source": "storage/topics/rv-outdoor-28/galhigh.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a"}
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
stage: "handed-over"
branch: "fix/rv-far-gallery-29"
worktree: "mume3d-rv-stone-29"
stage_note: "Merged 0602edeb42 for House Kit combined gate. b3040224521e74c701a3ac688499786f75213011. Check the two stair bays and courtyard slab from 7996 and 8035."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit Rivendell", "machine": "archalpha", "worktree": "mume3d-rv-stone-29", "branch": "fix/rv-far-gallery-29", "started": "2026-12-29T11:24:45Z"}
---

# FIX.2304 — Keep the main house galleries under the observatory at valley distance
## Goal and scope

House kit user 29 December 2026. “Question about the dome an observatory - are there any supports? Because it looked like hanging in the air. Check this part, check the main house for consistency”
Arch e3aeca3945e6 confirms no distant arcade. At 6.5 cells the roof can remain beyond the five-cell room window.

## Acceptance

- Show the stacked stair supports below the distant observatory from 7996, swap to real arches near the bridge and leave other rooms, room reach, stair clearance and cutaways unchanged.

## Validation

Check normal first person from 7996 and 8035. Keep map mode and distant houses in other frames unchanged.

## Independent review 2026-12-29 · b3040224521e · galleryreview and galleryhigh

- reviewer: galleryreview and galleryhigh
- model: Codex
- day: 2026-12-29
- sha: b3040224521e
- verdict: land
- check: elven_lids_map_smoke
- remaining: Check the valley and bridge transition after combined import and bake.
- source: storage/topics/rv-outdoor-28/galhigh.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a
