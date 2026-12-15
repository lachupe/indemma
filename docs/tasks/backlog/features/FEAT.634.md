---
id: "FEAT.634"
kind: "feature"
status: "open"
priority: "P2"
area: "presentation/graphics"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Street flags look smaller against the same person and buildings, with distinct joints and relief."}
topic_plan: "docs/plan/visuals-track.md"
fast_check: "Compare the flag dimensions and unaffected layouts, check shader inputs"
deep_check: "Bree at walking and playing distance, square, rain, zoom and GPU terrain draws"
implementers: ["01a27933-e09a-7701-89c7-569e1def750d"]
stage: "fixing"
branch: "feat/paving-scale-dec15"
assignment: {"session": "01a27933-e09a-7701-89c7-569e1def750d", "machine": "archalpha", "started": "2026-12-15T22:21:37Z"}
---

# FEAT.634 — Scale town paving to people and buildings
## Goal and scope

Advanced Graphics, 2026-12-15. The user on the FEAT.632 walking image: “the stones seem too big, compare to the person and the houses. They are usually smaller.” The user also requested a detailed handover for another model attached through the new tools. See ADR 0385. This follows the hand-laid courses in [FEAT.630](FEAT.630.md) and the broken corners in [FEAT.632](FEAT.632.md).

The reported floor in Bree 117089 is terrain 3, floor 0. A paved road crossing this floor uses the floor flags, even though its road style is 3. Changing only the 25 × 20 cm setts would miss this picture. The starting flag dimensions are 64 × 46 cm before splitting and jitter, compared to the 1.7 m figure. The same layout also draws marble, tile and dwarven land cover.

Fact and owner: world.town_ground in terrain_body.gdshaderinc selects a layout. road_stones.gdshaderinc owns the dimensions and relief, shared with the world via land_way.gdshaderinc.

## Acceptance

- Smaller street flags are visible at the same camera and resolution against the unchanged figure, lamp, gate and house. Keep the hand-laid courses and broken patches.
- Match room streets and their land counterparts, including broken flags. Scale joints, wear and parallax with the stone. Preserve specialty floors, existing smaller setts and country stones (ADR 0076).
- Preserve Fine ground, zoom readability, street widths and the texture input limit (ADR 0293). Check the material with and without rain.

## Validation

Capture rooms: 117089 117078
Compare walk, paving, square and zoom with FEAT.632. Draw room and both world paths on Mobile and OpenGL. Check the underlying stone fields against their parent for the unaffected layouts. Run the shader input, room materials and shader checks.

## Decisions and evidence

## Handoff / resume
