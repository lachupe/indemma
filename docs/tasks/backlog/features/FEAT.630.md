---
id: "FEAT.630"
kind: "feature"
status: "open"
priority: "P2"
area: "presentation/graphics"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Straight but uneven stone courses, soft shoulders, wet material differences and contact below buildings and props in matching Bree views"}
topic_plan: "docs/plan/visuals-track.md"
fast_check: "Shader and graphics smoke tests plus matched Bree street view"
deep_check: "Compare dry and wet ground, junction, wall and prop bases at play distance and close, including distance fade and renderer fallbacks"
implementers: ["01a27933-e09a-7701-89c7-569e1def750d"]
stage: "fixing"
branch: "feat/handlaid-paving-dec15"
assignment: {"session": "01a27933-e09a-7701-89c7-569e1def750d", "machine": "archalpha", "started": "2026-12-15T21:04:30Z"}
---

# FEAT.630 — Hand-laid town paving without repeating waves in the courses
## Goal and scope

Advanced Graphics, 2026-12-15. “Can you make cobblestones look a bit more realistic? This sinus wave kinda bites me.” Follow-up, “And please, continue with you list of next items”. Carry the four changes through the same street scene. The atlas stays paused. The user asked about shader size and the 16-input cap.

Bree's example is a flagstone street. Flags and setts use the same course function for the room and open land. Several sine terms move consecutive rows in step. The existing per-stone differences in length, tilt, chips and cracks don't break that rhythm. Keep the distinction between cut town paving and round country stones (ADR 0076), the installed grain and Fine ground (FEAT.629), and the input limit (ADR 0293).

Fact and owner: world.town_ground in terrain_body.gdshaderinc uses road_stones.gdshaderinc for the shared height field and road_line.gdshaderinc for the road footprint. render.atmosphere in GraphicsSettings controls contact shadows.

## Acceptance

- At play distance and close, town stones sit in mostly straight courses. No shared rolling wave, ruler-straight grid or second pattern over the scan. Show individual worn edges and dirt in the joints.
- At road junctions fade the ruts before the nearest branch changes. Feather road shoulders into the surrounding earth or turf and leave room for dirt by building bases. Preserve exits and road widths.
- In the rain, distinguish smooth stone tops, rougher joints and wet earth. Keep standing water and frost separate.
- Keep shadows close to the bases of walls and props. Respect the existing Contact shadows switch and renderer limits. Preserve a clear figure without dark halos.
- No new texture inputs, passes or controls. Keep every renderer variant within 16 declared texture inputs.

## Validation

Capture rooms: 117078 117089
Use the Bree square, wheel tracks at the junction, paving at play and walking distances, rain and an overview. Compare the same cameras with Enhanced enabled. Check shader inputs, shader_compile_smoke, room_materials_smoke, graphics_settings_smoke, lighting_smoke and architecture_smoke.

## Decisions and evidence

Compare against 9b2813d3a3, which includes the scanned grain layer.

## Handoff / resume

2026-12-15 Europe/Berlin. Working on feat/handlaid-paving-dec15.
