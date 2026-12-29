---
id: "FIX.2289"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "All seven Rivendell strut shells and both homestead shutters face outward without moving any vertex or changing their finish. On wide and deep elven roofs place the chimney collar by distance perpendicular to the ridge. Preserve existing wide roofs."}
topic_plan: "self"
fast_check: "tests.test_rivendell_r9 and tests.test_elven_dress"
deep_check: "Inspect roof and shutter materials after combined import"
---

# FIX.2289 — Face mirrored roof braces and shutters outward and fit chimney feet across the ridge
## Goal and scope

House kit user 29 December 2026. “Align with the Arch house kit session on the fixes, please. review”
Arch assigned HKP-P2B-1, HKP-P2B-2 and HKP-S8-1 in 45fe8ca7367b. Reflections after winding calculation invert the strut and left shutter. Tall plans use the wrong chimney coordinate.

## Acceptance

- All seven Rivendell strut shells and both homestead shutters face outward without moving any vertex or changing their finish. On wide and deep elven roofs place the chimney collar by distance perpendicular to the ridge. Preserve existing wide roofs.

## Validation

Compare signed component volumes on the tracked GLBs and collar height on 8 by 16 and 16 by 8 plans. The single combined house kit import stays with Arch.
