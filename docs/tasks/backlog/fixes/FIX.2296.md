---
id: "FIX.2296"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House kit Rivendell"
verification: {"scenario": "All individual dome faces point out from the vertex mean without changing world points. Apply tallest caps to landmark scale and retain smaller pieces."}
topic_plan: "self"
fast_check: "tests.test_rivendell_r9 and tests.test_elven_landmarks"
deep_check: "Recheck the regenerated dome after roof refresh"
review: {"reviewer": "paneread and panehigh", "model": "Codex", "day": "2026-12-29", "sha": "dcb23946e79f", "verdict": "land", "check": ["test_rivendell_r9.py", "test_elven_landmarks.py"], "remaining": "Arch to refresh roofs and miniature after merge and rerun against checked-in data.", "source": "storage/topics/rv-outdoor-28/panehigh.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a"}
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
stage: "handed-over"
branch: "fix/rv-pane-29"
worktree: "mume3d-rv-stone-29"
stage_note: "For Arch House Kit combined gate at dcb23946e79fa11f242cd7d4381807b0cd98f88d. 13 staged tests passed. Outward glass faces and height caps. Arch holds generated data refresh."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit Rivendell", "machine": "archalpha", "worktree": "mume3d-rv-stone-29", "branch": "fix/rv-pane-29", "started": "2026-12-29T10:59:41Z"}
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
