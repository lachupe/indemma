---
id: "FEAT.629"
kind: "feature"
status: "open"
priority: "P2"
area: "presentation/graphics"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Roads show finer texture without seams, double joints, wet glare or interference with special floors", "scenario": "Fine ground switches off and the procedural treatment remains usable"}
topic_plan: "docs/plan/visuals-track.md"
fast_check: "Room material and shader input checks with Fine ground on and off"
deep_check: "Compare fixed Bree views, including rain, from close range through the distance fade with GPU measurements"
implementers: ["01a27933-e09a-7701-89c7-569e1def750d"]
stage: "fixing"
branch: "feat/ground-material-dec15"
assignment: {"session": "01a27933-e09a-7701-89c7-569e1def750d", "machine": "archalpha", "started": "2026-12-15T20:03:12Z"}
---

# FEAT.629 — Fine ground in local spaces — scanned materials on paths and paving, with a matched Bree comparison
## Goal and scope

Advanced Graphics, 2026-12-15. “Ok, lets pause the atlas work for a moment.” “What can we do with the ground shader? You proposed to use actual proper textures. Can we POC and possibly land this?”

The [advanced graphics epic](FEAT.624.md) covers both terrain and street materials. The world already uses the [ground pack](../../../../assets/ground/README.md). This trial reuses its scanned albedo, normal and occlusion maps on the room shader's earth, gravel and stone. Leave the distant atlas, land bake, layout, routes and the separate FEAT.259 instance terrain work alone. Keep the existing Fine ground switch. Preserve country fieldstones and urban paving (ADR 0076) and stay within 16 samplers (ADR 0293).

Fact and owner: world.town_ground in terrain_body.gdshaderinc. Keep the floor kinds and the road styles already chosen. Reuse the same arrays as the land renderer.

## Acceptance

- Compare the same camera and light with only the new contribution switched off and on. Fine aggregate and soil should read at walking distance without obscuring ruts, paving joints, the figure or authored tint.
- Keep sample coordinates continuous across room boundaries. Ease detail out at small screen footprints. Keep culture floors, boards, water, snow and puddles readable.
- Fine ground Off, a missing pack and Compatibility retain the procedural treatment. Avoid a new pass, second pack, per-frame loads and changes to the terrain mesh.
- Record warmed GPU times with the picture comparison before deciding whether to submit the change. The first look and independent verification stay open.

## Validation

Capture rooms: 117078 117089 117079
Run room_materials_smoke, shader_compile_smoke, graphics_settings_smoke and tests/test_shader_inputs.py. Compare dry, wet, near and pulled-back views with the same room and real Graphics states.

## Decisions and evidence

Use fine grain over the existing joint pattern so the scanned detail cannot draw a competing set of seams. Retain the existing height-derived stone relief and use the pack's normal and occlusion channels for small-scale texture. The pack has no roughness channel.

## Handoff / resume

2026-12-15 Europe/Berlin. Trial on feat/ground-material-dec15. Visual results pending.
