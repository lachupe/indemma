---
id: "FIX.2117"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "cover_plan_smoke passes the swing and sheaf checks with a built room"}
topic_plan: "self"
fast_check: "cover_plan_smoke"
deep_check: "Verify clearance before and after the room view is built"
---

# FIX.2117 — Build the cover clearance test room with its stored door swing facts
## Goal and scope

The coordinator requested this isolated repair on the board in cdaafb7ec07c. The user asked for the grass and rocks to continue. Their check exposed a test fixture that predates the built facts introduced by FIX.2023.

## Acceptance

- Give the test view the same door swing facts as the production view. Preserve each clearance check and runtime behaviour.

## Validation

cover_plan_smoke

## Decisions and evidence

The missing room still reads its catalogue. The completed room now consults its saved facts. The previous mock only provided a catalogue.
