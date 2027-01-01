---
id: "FEAT.934"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Approach 7642 from the west, inspect south door at 7874 and all four lookout directions at 7875"}
topic_plan: "self"
fast_check: "Run tower geometry checks and generated plan comparisons"
deep_check: "Inspect landed approach, sentry room and lookout in game"
track: "House kit"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House Kit Rivendell"]
landed: "3c7a504f76fd 2027-01-01"
landed_work: "fad03b6bcb06"
review: {"reviewer": "Codex review_high", "model": "Codex", "day": "2027-01-01", "sha": "fad03b6bcb06", "verdict": "land", "check": ["test_watch_rooms.py", "test_badland_tower.py"], "source": "Independent Codex reviews in storage/topics/site-atlas-0101/review-high.md and review-towers.md. Gate and post-bake views still due.", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "landed": "3c7a504f76fd 2027-01-01"}
closed: "2027-01-01"
---

# FEAT.934 — Grey Mountains dark tower, slate entrance, sentry murals and lookout
## Goal and scope

User on 2027-01-01 — “You implement the dark tower in grey mountains”

7642 north to 7874. Preserve compact slate body and approach, defaced mural, high slits, four open windows in 7875. Separate from Fornost. Follow the site atlas, preserve approved seats, routes and independent indoor scale.

## Acceptance

- 7642 north to 7874. Preserve compact slate body and approach, defaced mural, high slits, four open windows in 7875. Separate from Fornost.
- Keep the existing exits traversable and door states shared. Check both sides in the scheduled world.

## Validation

Review generated geometry and focused tests before landing. Check the approach after the shared bake.

## Decisions and evidence

Private site atlas of 2027-01-01, Grey Mountains and Fornost road books.

## Independent review 2027-01-01 · fad03b6bcb06 · Codex review_high

- reviewer: Codex review_high
- model: Codex
- day: 2027-01-01
- sha: fad03b6bcb06
- verdict: land
- check: test_watch_rooms.py, test_badland_tower.py
- source: Independent Codex reviews in storage/topics/site-atlas-0101/review-high.md and review-towers.md. Gate and post-bake views still due.
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a
