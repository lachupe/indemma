---
id: "FEAT.632"
kind: "feature"
status: "open"
priority: "P2"
area: "presentation/graphics"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Broken stones leave uneven pockets and grounded scenery keeps legible bases in Bree daylight without a dark rim"}
topic_plan: "docs/plan/visuals-track.md"
fast_check: "Shader and lighting checks with unchanged sampler inventory"
deep_check: "Compare the same street at walking and playing distance in clear weather and rain, and toggle contact shadows in the square"
implementers: ["01a27933-e09a-7701-89c7-569e1def750d"]
stage: "fixing"
branch: "feat/paving-wear-dec15"
assignment: {"session": "01a27933-e09a-7701-89c7-569e1def750d", "machine": "archalpha", "started": "2026-12-15T21:49:15Z"}
---

# FEAT.632 — Worn paving gaps and contact shadows beneath scenery
## Goal and scope

Advanced Graphics, 2026-12-15. After seeing the revised Bree paving and walking views for [FEAT.630](FEAT.630.md), the user said “Looks much better! Continue”. Preserve that direction. This follow-up tackles the two remaining issues in those pictures, rectangular patches where a slab has gone and weak daylight contact under scenery. Keep the atlas paused and all shaders within 16 declared texture inputs (ADR 0293).

Fact and owner: world.town_ground uses the shared road_stones.gdshaderinc height field for room and land. render.atmosphere in GraphicsSettings controls contact shadows (ADR 0372). Preserve the distinction between cut streets and country fieldstones (ADR 0076).

## Acceptance

- In the same Bree walking view a missing stone reads as a depression containing grit and broken stone. Preserve its position and keep intact flags, courses and fieldstones unchanged.
- Keep the surface that lights, casts shadows and displaces the parallax consistent. Avoid repeating detail or sparkling grit at play distance. Add no textures or passes.
- Compare the bases of the fountain, fence and posts with contact shading disabled and enabled. Keep the stronger treatment only if the comparison shows a useful change without a dark rim. Preserve explicit Off, Classic and renderer fallbacks.

## Validation

Capture rooms: 117089 117078
Compare daytime paving, close gaps, the junction, rain and the high view against the FEAT.630 pictures. Run shader input and material checks, lighting, graphics and architecture tests plus focused off-screen draws.

## Decisions and evidence

The old missing-slab case sets coverage to zero and the height to a fixed fraction of the joint fill. This wipes out every varying edge within that cell. Reuse the same surface noise the height function already reads.

## Handoff / resume

2026-12-15 Europe/Berlin. Stacked on feat/handlaid-paving-dec15 at ab49e17c3c. Positive first look conveyed on the board. Independent verification remains separate.
