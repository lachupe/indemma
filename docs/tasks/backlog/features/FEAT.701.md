---
id: "FEAT.701"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Hill, road and farms stay recognisable from ground to survey", "measurement": "Report matched frame time distribution, peak memory, instances and settling"}
worker_size: "medium"
topic_plan: "docs/plan/land-improvement-track.md"
fast_check: "landscape_view_rules_smoke and lighting_smoke, pull back from 2232"
deep_check: "Replay all three views with atlas and renderer fallbacks and measure travel"
---

# FEAT.701 — Shire valley — daylight, distance transitions and travel cost
## Goal and scope

The user, 2026-12-20, “Refine this, add additional track for Land improvement” and “You refine, deepseek implements.” See the [Shire reference views and shared acceptance](../../../plan/land-improvement-track.md).

Integrate the preceding three outcomes. Tune the rural transition from near detail to distant colour using the existing camera and lighting. Keep global graphics work on its present track.

Depends on: FEAT.700 (Farmland)
Fact and owner: camera.atlas_amount in CameraController.atlas_amount and land.far_texels in bake/far/far_levels.py (ADRs 0069, 0373 and 0377).

## Acceptance

- Replay the three saved views in daylight and overcast. Keep the ridge, road, orchard and grain legible while pulling back and rotating without a colour jump.
- Compare atlas off and auto. Retain relief, occlusion, discovery and picking. Report renderer differences and performance changes before user review.

## Validation

Capture rooms: 2226 2232 2234 2043

landscape_view_rules_smoke and lighting_smoke. Run the matched travel comparison from the plan on Forward+, Mobile and Compatibility.

## Decisions and evidence

Use the first ticket’s baseline. Record the result for each reference separately and show the user the full comparison before expansion.

## Handoff / resume

2026-12-20 · Planning only. DeepSeek implementation and independent review pending. Start with the shared comparison protocol.
