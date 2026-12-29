---
id: "FIX.2316"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Woodland Shrine 21915 petals stay legible on both faces without overlapping glass."}
topic_plan: "self"
fast_check: "tests/test_lorien_shrine.py"
deep_check: "Inspect regenerated shrine pane faces at oblique angles."
---

# FIX.2316 — Separate the Woodland Shrine stained glass petals from the pane in Lórien
## Goal and scope

User on 29 December 2026 in House kit Rivendell — “Keep going, please. Have the workers fix the remaining issues, including the shrine in Lorien. And show me the Rivendell walk once the bake lands.”

## Acceptance

- The petals in Lórien's Woodland Shrine 21915 cover the glass once without flicker.
- Preserve the stained colours, lead and two-sided view.

## Validation

Run tests/test_lorien_shrine.py. View the regenerated glass obliquely from both sides.

## Decisions and evidence

See storage/topics/rv-outdoor-28/elven-review.md and the room description. Keep the existing map and exits.
