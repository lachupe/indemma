---
id: "FEAT.777"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/test_status_page.py: the Machines panel shows each machine's swap, free of total"}
topic_plan: "self"
fast_check: "tests/test_status_page.py"
deep_check: "tests/test_status_board.py"
implementers: ["5ecc9e93-87be-5f95-9c96-cd78e101d8e7", "Small fixes"]
landed: "49c67c61e7ff 2026-12-25"
landed_work: "49c67c61e7ff"
review: {"reviewer": "indemma-reviewer (fresh read-only agent, Opus)", "day": "2026-12-25", "sha": "49c67c61e7ff", "verdict": "land", "check": ["test_status_page.py"], "source": "storage/small-fixes-1225/review-777.md", "topic": {}, "recorded_by": "5ecc9e93-87be-5f95-9c96-cd78e101d8e7", "landed": "49c67c61e7ff 2026-12-25"}
proven: "41f2acb1c431 2026-12-25 test_status_page.py"
proof_landing: "49c67c61e7ff 2026-12-25"
closed: "2026-12-25"
---

# FEAT.777 — Status page: each machine shows its swap beside RAM and disk
## Goal and scope

Request (the user, 2026-12-25): "Add swap for the machines status panel"
Outcome: each machine on the status page shows a Swap meter (free of total) between RAM and Disk, from the machine's snapshot. The text board stays as it is.
Constraints: a machine whose snapshot is older than this shows "no data"; one without swap shows "none set up".

## Acceptance

- The Machines panel shows "Swap" with free and total GB and a bar of what is used; under 4 GB free it is marked as a warning.

## Validation

- check: tests/test_status_page.py

## Decisions and evidence

The assistant chose the 4 GB warning mark, the same as RAM's.

## Handoff / resume

Implemented: feat/status-swap-1225 @ 49c67c61e7fff2fea1053867f3d4d9fa8fd80665
Next action: independent review, then the landing. The board's service has to be restarted once it is on main.

## Independent review 2026-12-25 · 49c67c61e7ff · indemma-reviewer (fresh read-only agent, Opus)

- reviewer: indemma-reviewer (fresh read-only agent, Opus)
- day: 2026-12-25
- sha: 49c67c61e7ff
- verdict: land
- check: test_status_page.py
- source: storage/small-fixes-1225/review-777.md
- recorded_by: 5ecc9e93-87be-5f95-9c96-cd78e101d8e7
