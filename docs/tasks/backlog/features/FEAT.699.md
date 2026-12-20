---
id: "FEAT.699"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"visual": "The hill reads in profile and the road follows it without ledges", "scenario": "Footing, road and picking agree across the crest"}
worker_size: "medium"
topic_plan: "docs/plan/land-improvement-track.md"
fast_check: "land_bake_held_smoke and path_land_smoke, inspect 2232"
deep_check: "Traverse both sides, rotate and compare ground hits with atlas off and on"
---

# FEAT.699 — Shire hill and road — continuous slopes and grounded verges
## Goal and scope

The user, 2026-12-20, “Refine this, add additional track for Land improvement” and “You refine, deepseek implements.” See the [Shire reference views and shared acceptance](../../../plan/land-improvement-track.md).

After the meadow comparison, follow the road around the crest. Resolve observed steps at the shared surface or road seating owner. Keep held heights and existing roads.

Depends on: FEAT.698 (Meadow)
Fact and owner: ground.drawn_relief in ReliefHeight.drawn_height and way.ground in bake/ways/seat_queue.py (ADRs 0017 and 0377).

## Acceptance

- Rotate across 2232. The hill rises smoothly above the farms and the gravel bends with it. Verges blend into grass without burying the road.
- Traverse and pick both flanks. Ground, feet and road agree at the crest and joins with atlas off and on.

## Validation

Capture rooms: 2232 2233 2234

land_bake_held_smoke and path_land_smoke. Compare the same crest from opposite sides and check the orchard footing below.

## Decisions and evidence

The seed describes a hill above fields with a road on the west and north. Confirm actual relief before proposing a bake change.

## Handoff / resume

2026-12-20 · Planning only. DeepSeek implementation and independent review pending. Start with the shared comparison protocol.
