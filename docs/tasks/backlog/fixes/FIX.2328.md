---
id: "FIX.2328"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "01a2b484-7cd8-7d62-942e-dcd483625d8a"
verification: {"scenario": "The closed sides of the Great Library use living wood with screens and an unobstructed east opening."}
topic_plan: "self"
fast_check: "tests/test_lorien_flet_dressing.py"
deep_check: "mallorn_city_smoke"
review: {"reviewer": "treesreview", "model": "Codex", "day": "2026-12-29", "sha": "f3f48653e5c8", "verdict": "land", "check": ["test_lorien_flet_dressing.py", "mallorn_city_smoke"], "source": "storage/topics/rv-outdoor-28/trees-review.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a"}
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a"]
stage: "handed-over"
branch: "fix/trees-fit-29"
worktree: "mume3d-trees-fit-29"
stage_note: "The Great Library has living wood between screens on its closed sides. Reviewed and pushed at a1bb949ad2 for the Arch house-kit combined gate. 170 Python checks passed."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "machine": "archalpha", "worktree": "mume3d-trees-fit-29", "branch": "fix/trees-fit-29", "started": "2026-12-29T14:17:31Z"}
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
