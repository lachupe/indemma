---
id: "FIX.2215"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "The vaulted aisle has no plank or sky gap."}
topic_plan: "self"
fast_check: "ceiling_halls_smoke"
deep_check: "Inspect 97325 eyes west and 97326 eyes east for a continuous vault."
---

# FIX.2215 — Let the vault continue over the open Dum Khazdul aisle without a straight panel across it
## Goal and scope

The user, 2026-12-28, on the west-facing capture of 97325

> Dum khazdul has this straigh plain "mountain" plank in upper part if the screen. Does nit fit well

## Acceptance

- Carry a matching stone vault through the open aisle without a straight slab at the room boundary.
- Keep end faces at closed walls, differing heights and partial openings. Preserve the existing pillars, graded floor and the canopy clearance from FIX.2197.

## Validation

Capture rooms: 97325, 97326

Compare the west view at eye height with <storage>/ered1228/headroom/checked/descent-west.png. Check looking back through the same join.
