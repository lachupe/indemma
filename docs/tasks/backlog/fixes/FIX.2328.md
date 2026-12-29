---
id: "FIX.2328"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The closed sides of the Great Library use living wood with screens and an unobstructed east opening."}
topic_plan: "self"
fast_check: "tests/test_lorien_flet_dressing.py"
deep_check: "mallorn_city_smoke"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a"]
landed: "01974e0c0c5f 2026-12-29"
landed_work: "a1bb949ad2fa"
review: {"reviewer": "treesreview", "model": "Codex", "day": "2026-12-29", "sha": "f3f48653e5c8", "verdict": "land", "check": ["test_lorien_flet_dressing.py", "mallorn_city_smoke"], "source": "storage/topics/rv-outdoor-28/trees-review.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "landed": "01974e0c0c5f 2026-12-29"}
stage: "live"
stage_note: "Missing to close: a review of what landed (1 commit(s) with changes after the judged f3f48653e5c8) \u00b7 planned: scenario \u00b7 The closed sides of the Great Library use living wood with screens and an unobstructed east opening."
---

# FIX.2328 — Weave living mallorn wood into the Great Library's screened walls in Lórien
## Goal and scope

User on 29 December 2026 in House kit Rivendell — “Keep going, please. Have the workers go through Lorien and the other elven places and use this kit wherever it fits the room descriptions. Keep ost-in-edhil out tho.”

## Acceptance

- In the Great Library 22020, living wood frames the closed sides and leaves the screens and curtains visible.
- Preserve the east opening, trunk cutout, adjoining talan and Hall of Celeborn.

## Validation

Run tests/test_lorien_flet_dressing.py and mallorn_city_smoke. Check actual walls and unobstructed exits in the installed world.

## Decisions and evidence

Reuse the approved full and half wall models in 3cb32ec695. Retain the layout, exits and material distinctions in the room descriptions.

## Independent review 2026-12-29 · f3f48653e5c8 · treesreview

- reviewer: treesreview
- model: Codex
- day: 2026-12-29
- sha: f3f48653e5c8
- verdict: land
- check: test_lorien_flet_dressing.py, mallorn_city_smoke
- source: storage/topics/rv-outdoor-28/trees-review.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a
