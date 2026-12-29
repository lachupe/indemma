---
id: "FIX.2289"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "All seven Rivendell strut shells and both homestead shutters face outward without moving any vertex or changing their finish. On wide and deep elven roofs place the chimney collar by distance perpendicular to the ridge. Preserve existing wide roofs."}
topic_plan: "self"
fast_check: "tests.test_rivendell_r9 and tests.test_elven_dress"
deep_check: "Inspect roof and shutter materials after combined import"
landed: "26bf02dc1f3a 2026-12-29"
landed_work: "26bf02dc1f3a"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell", "unassigned"]
review: {"reviewer": "closing-review-1230", "day": "2026-12-30", "sha": "39ef2040aa13", "verdict": "land", "check": ["test_rivendell_r9.py", "test_elven_dress.py"], "source": "<storage>/topics/house-kit-tickets-1229/closing-review-2.md", "landed": "26bf02dc1f3a 2026-12-29", "topic": {}, "recorded_by": "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"}
closed: "2026-12-30"
---

# FIX.2289 — Face mirrored roof braces and shutters outward and fit chimney feet across the ridge
## Goal and scope

House kit user 29 December 2026. “Align with the Arch house kit session on the fixes, please. review”
Arch assigned HKP-P2B-1, HKP-P2B-2 and HKP-S8-1 in 45fe8ca7367b. Reflections after winding calculation invert the strut and left shutter. Tall plans use the wrong chimney coordinate.

## Acceptance

- All seven Rivendell strut shells and both homestead shutters face outward without moving any vertex or changing their finish. On wide and deep elven roofs place the chimney collar by distance perpendicular to the ridge. Preserve existing wide roofs.

## Validation

Compare signed component volumes on the tracked GLBs and collar height on 8 by 16 and 16 by 8 plans. The single combined house kit import stays with Arch.

## Independent review 2026-12-29 · 26bf02dc1f3a · reflectread and reflecthigh

- reviewer: reflectread and reflecthigh
- model: Codex
- day: 2026-12-29
- sha: 26bf02dc1f3a
- verdict: land
- check: test_rivendell_r9.py, test_elven_dress.py
- remaining: Inspect brace and shutter after combined import.
- source: storage/topics/rv-outdoor-28/refhigh.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a

## Independent review 2026-12-30 · 39ef2040aa13 · closing-review-1230

- reviewer: closing-review-1230
- day: 2026-12-30
- sha: 39ef2040aa13
- verdict: land
- check: test_rivendell_r9.py, test_elven_dress.py
- source: <storage>/topics/house-kit-tickets-1229/closing-review-2.md
- recorded_by: bc410bdf-7d74-5f6b-bc84-caa0fd7f992c
