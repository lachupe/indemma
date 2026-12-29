---
id: "FIX.2296"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "All individual dome faces point out from the vertex mean without changing world points. Apply tallest caps to landmark scale and retain smaller pieces."}
topic_plan: "self"
fast_check: "tests.test_rivendell_r9 and tests.test_elven_landmarks"
deep_check: "Recheck the regenerated dome after roof refresh"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
landed: "dcb23946e79f 2026-12-29"
landed_work: "dcb23946e79f"
review: {"reviewer": "paneread and panehigh", "model": "Codex", "day": "2026-12-29", "sha": "dcb23946e79f", "verdict": "land", "check": ["test_rivendell_r9.py", "test_elven_landmarks.py"], "remaining": "Arch to refresh roofs and miniature after merge and rerun against checked-in data.", "source": "storage/topics/rv-outdoor-28/panehigh.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "landed": "dcb23946e79f 2026-12-29"}
stage: "live"
stage_note: "Missing to close: the rest of the work: Arch to refresh roofs and miniature after merge and rerun against checked-in data. \u00b7 planned: scenario \u00b7 All individual dome faces point out from the vertex mean without changing world points. Apply tallest caps to landmark scale and retain smaller pieces."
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
