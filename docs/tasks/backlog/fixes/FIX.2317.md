---
id: "FIX.2317"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Fountain Square 8006 shows water and a soft glow from a central clear crystal."}
topic_plan: "self"
fast_check: "tests/test_fountain_water.py"
deep_check: "Check the fountain in the square and from the courtyard."
---

# FIX.2317 — Restore the water and soft crystal glow to Ulmo's fountain in Rivendell
## Goal and scope

User on 29 December 2026 in House kit Rivendell — “Keep going, please. Have the workers fix the remaining issues, including the shrine in Lorien. And show me the Rivendell walk once the bake lands.”

## Acceptance

- Rivendell Fountain Square 8006 shows water beneath Ulmo and a clear crystal with a soft radiance.
- Preserve the copper statue and the other fountain variants.

## Validation

Run tests/test_fountain_water.py. Check the installed fountain from the courtyard and the square.

## Decisions and evidence

See storage/topics/rv-outdoor-28/elven-review.md and the room description. Keep the existing map and exits.
