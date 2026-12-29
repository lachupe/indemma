---
id: "FIX.2304"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Show the stacked stair supports below the distant observatory from 7996, swap to real arches near the bridge and leave other rooms, room reach, stair clearance and cutaways unchanged."}
topic_plan: "self"
fast_check: "elven_lids_map_smoke"
deep_check: "Compare arch from the valley and bridge after bake"
---

# FIX.2304 — Keep the main house galleries under the observatory at valley distance
## Goal and scope

House kit user 29 December 2026. “Question about the dome an observatory - are there any supports? Because it looked like hanging in the air. Check this part, check the main house for consistency”
Arch e3aeca3945e6 confirms no distant arcade. At 6.5 cells the roof can remain beyond the five-cell room window.

## Acceptance

- Show the stacked stair supports below the distant observatory from 7996, swap to real arches near the bridge and leave other rooms, room reach, stair clearance and cutaways unchanged.

## Validation

Check normal first person from 7996 and 8035. Keep map mode and distant houses in other frames unchanged.
