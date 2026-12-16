---
id: "FIX.1173"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Full entrance where space allows and compact fallback where constrained"}
topic_plan: "self"
fast_check: "Compare full and border-only mouth choices"
deep_check: "Walk both directions and check adjacent road clearance"
---

# FIX.1173 — Give single-room, single-entry caves a full entrance when space permits
## Goal and scope

User request f49c411ede1a272a6d98cf7705202a89, install 86c4c606, 2026-12-15, Stock Road 2972

> this cave to the north needs a better entrance. Please, fix cases where there is just ONE room, one cave, one entrace. It doesn't have to use the same small entrance we created for the cases when there is little space and it has to fit in the border region of the parent room.

The picture shows a small opening north of the road. Check available ground with wayin.drawn in bake/planes/mouth_choice.py drawn_table.

## Acceptance

- A single-room cave with one entrance uses a full mouth when its approach and footprint fit. Verify from the road and at the threshold.
- Keep a compact opening where only the parent border fits. Leave adjacent paths clear and preserve multi-room entrances.

## Validation

Compare roomy and constrained sites in mouth_rule_smoke and cave_mouths_smoke. Check grounding and both travel directions.

Capture rooms: 2972

## Request picture

<keep>/finds/request-pictures/FIX.1173.webp
