---
id: "FIX.2296"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "All individual dome faces point out from the vertex mean without changing world points. Apply tallest caps to landmark scale and retain smaller pieces."}
topic_plan: "self"
fast_check: "tests.test_rivendell_r9 and tests.test_elven_landmarks"
deep_check: "Recheck the regenerated dome after roof refresh"
landed: "dcb23946e79f 2026-12-29"
landed_work: "dcb23946e79f"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell", "unassigned"]
review: {"reviewer": "closing-review-1230", "day": "2026-12-30", "sha": "39ef2040aa13", "verdict": "land", "check": ["test_rivendell_r9.py", "test_elven_landmarks.py"], "source": "<storage>/topics/house-kit-tickets-1229/closing-review-2.md", "landed": "dcb23946e79f 2026-12-29", "topic": {}, "recorded_by": "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"}
closed: "2026-12-30"
---

# FIX.2296 — Orient Rivendell glass pane faces outward and respect landmark height caps
## Goal and scope

House kit user 29 December 2026. “Align with the Arch house kit session on the fixes, please. review”
Arch assigned HKP-S8-3 and HKP-S8-4 in eefd316c85cd. Bounding box centre can lie outside a tapered pane. Landmark config drops tallest.

## Acceptance

- All individual dome faces point out from the vertex mean without changing world points. Apply tallest caps to landmark scale and retain smaller pieces.

## Validation

Check each face independently and cap both tall and short sample pieces. Arch owns the generated roof and miniature refresh.

## Independent review 2026-12-29 · dcb23946e79f · paneread and panehigh

- reviewer: paneread and panehigh
- model: Codex
- day: 2026-12-29
- sha: dcb23946e79f
- verdict: land
- check: test_rivendell_r9.py, test_elven_landmarks.py
- remaining: Arch to refresh roofs and miniature after merge and rerun against checked-in data.
- source: storage/topics/rv-outdoor-28/panehigh.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a

## Independent review 2026-12-30 · 39ef2040aa13 · closing-review-1230

- reviewer: closing-review-1230
- day: 2026-12-30
- sha: 39ef2040aa13
- verdict: land
- check: test_rivendell_r9.py, test_elven_landmarks.py
- source: <storage>/topics/house-kit-tickets-1229/closing-review-2.md
- recorded_by: bc410bdf-7d74-5f6b-bc84-caa0fd7f992c
