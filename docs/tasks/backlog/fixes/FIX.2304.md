---
id: "FIX.2304"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Show the stacked stair supports below the distant observatory from 7996, swap to real arches near the bridge and leave other rooms, room reach, stair clearance and cutaways unchanged."}
topic_plan: "self"
fast_check: "elven_lids_map_smoke"
deep_check: "Compare arch from the valley and bridge after bake"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
landed: "cb96c3f962c4 2026-12-29"
landed_work: "b3040224521e"
review: {"reviewer": "galleryreview and galleryhigh", "model": "Codex", "day": "2026-12-29", "sha": "b3040224521e", "verdict": "land", "check": ["elven_lids_map_smoke"], "remaining": "Check the valley and bridge transition after combined import and bake.", "source": "storage/topics/rv-outdoor-28/galhigh.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "landed": "cb96c3f962c4 2026-12-29"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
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

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
