---
id: "FIX.2340"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Keep the column rule for stacked flights. Verify a lateral landing by matching the top tread to the deck edge and return opening, rejecting gaps, backwards runs and sideways drift."}
topic_plan: "self"
fast_check: "tests/test_way_columns.py"
deep_check: "Check both northern bridge ends with the bake way verifier"
---

# FIX.2340 — Check the actual edge landing of a stair up to a raised deck
## Goal and scope

House kit user 29 December 2026. “Keep an eye on the gate, fix any failures and show me the Rivendell walk once the bake lands. Especially the northern bridge and stairs.”
hk-sides-trial11. In the approved layout the western stair centre lies outside the deck. The flight ends at its edge. The upper return marker sits inside the opening.

## Acceptance

- Keep the column rule for stacked flights. Verify a lateral landing by matching the top tread to the deck edge and return opening, rejecting gaps, backwards runs and sideways drift.

## Validation

Replay both pairs with the staged rectangles. No geometry change.
