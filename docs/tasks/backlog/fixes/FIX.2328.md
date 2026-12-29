---
id: "FIX.2328"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The closed sides of the Great Library use living wood with screens and an unobstructed east opening."}
topic_plan: "self"
fast_check: "tests/test_lorien_flet_dressing.py"
deep_check: "mallorn_city_smoke"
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
