---
id: "FEAT.633"
kind: "feature"
status: "open"
priority: "P1"
area: "presentation/towns"
renamed_from: []
owner: "unassigned"
verification: {"visual": "The Pony and a second building share detailed construction while remaining recognizable from the street", "scenario": "Walk the five rooms, return and pass the stable with all openings and cutaways intact"}
topic_plan: "docs/plan/bree-art.md"
fast_check: "Inspect the long street wall, an off-centre door and a recessed corner in daylight"
deep_check: "Follow the full route, compare lighting, adjacent roofs, player scale, repeated frontages and rendering cost"
blocked_on: "user"
---

# FEAT.633 — Bree house kit — build one continuous Prancing Pony from its five rooms and prove reuse across Bree
## Goal and scope

The user, 2026-12-15, “Well, refine, what do we need to build a perfect bree and prancing pony inn. Like on one of your images. Like PPI model or alike.”

Follow [Bree](../../../plan/bree-art.md) and [the Pony](../../../plan/prancing-pony-art.md). ADR 0382 establishes the full-size inn as the first trial. Keep FIX.1174 miniature visibility separate. The first playable trial depends on FIX.1172 and MAPEDIT.1450 restoring the layout. Build on FEAT.612 and keep its existing props where they fit.

## Acceptance

- Show one complete inn across the five rooms, a connected roof, aligned openings, a visible sign on the lamp and a usable porch from both street directions.
- Demonstrate a second building with different proportions and materials using the same kit. Keep all mapped exits, neighbouring buildings and genuine miniature behaviour intact.
- Check every Bree frontage before declaring town coverage. Preserve local exceptions and record any uncovered cases.

## Validation

Check one_building_smoke and plain_roof_smoke for grouping and roof regressions. Add a fixture with an off-centre door, a short return and adjacent buildings. Compare the same walk and frame costs in daylight and dusk. Include the cutaway and return, a nearby hillside home and an unaffected town.

Capture rooms: 117088 117078 117079 117610 117611 117612 117080 117081 117613 117620 117658 117705

## Ownership

Keep side.stretch_owner in side_stretches.plan and roof.numbers in MapRoof. Check ADRs 0234, 0334 and 0374. Trace TownFacades and RoomWindows from MapRoomView and register any new shared placement decision before implementation.

## Question for the user

- How closely should Bree follow the Pony model? Share its construction with varied houses, repeat pale blue broadly, or give the town more elaborate projecting storeys and irregular gables? This affects the kit styling only.
