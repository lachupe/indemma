---
id: "FEAT.716"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "Graphics"
verification: {"visual": "The named rooms, before and after from the play camera, judged by the user"}
topic_plan: "docs/plan/visuals-track.md"
fast_check: "room_materials_smoke"
deep_check: "Laptop pictures of the named rooms on Forward+ and Mobile"
implementers: ["3b786bc1-5468-50ca-bf93-782cf7ba770d", "Graphics"]
stage: "in-progress"
branch: "feat/bree-ground-716"
worktree: "mume3d-ground716"
assignment: {"session": "3b786bc1-5468-50ca-bf93-782cf7ba770d", "name": "Graphics", "machine": "archalpha", "worktree": "mume3d-ground716", "branch": "feat/bree-ground-716", "started": "2026-12-21T23:10:53Z"}
---

# FEAT.716 — Bree's ground looks walked on from the play camera: dirt at walls and doors, worn grass, broken edges between grounds
## Goal and scope

The user, 2026-12-21: "Then finish Bree." Step 6 of the [Bree plan](../../../plan/bree-finish.md), part of [FEAT.624](FEAT.624.md). The look, in the user's words: "Not photorealistic, muted, not really fantasy. But close to reality."

Why an earlier try failed: the user on the weathered wall feet of [FEAT.703](FEAT.703.md), 2026-12-21: "I literaly either dont see a thing or dont like what was done. What was the point? Where are the visual improvement? Where is variety? Detail? Fine small differences?" A change nobody sees at playing distance is a failure here.

Outcome, one complete change of the ground's drawing, without a bake:

1. Uneven dirt and grit along walls, fences and curbs, and a worn fan at every public door, visible from the play camera. Now `frontage_wear` and `wall_grime_sides` in `terrain_body.gdshaderinc` reach about 0.95 m and are gone past a pixel of 0.28.
2. Grass and yards with patches of dry, worn and darker grass, bare spots and a rough verge beside paving. Now they are one flat colour from the play camera.
3. Two grounds meet in a broken zone of about 1 to 2 m, where stones thin out into earth and grass creeps in. Now the zone in `land_blend` is 0.3 m.

Out of scope: house walls and their materials, raised pavements and curbs (House Kit). The neighbour's true floor kind and joined wheel tracks need a bake and become a ticket of their own once this is judged.

Fact and owner: the look of a room's ground, `src/runtime/world/shaders/terrain_body.gdshaderinc`. No new facts.

## Acceptance

- At 117089, 117088, 117078 and 117711, play camera, each of the three changes is seen at once beside the picture from before, without being told where to look.
- No straight colour edge between two rooms with open sides in those places.
- A secret door gives no outward sign. A closed side without a wall gets no dirt stripe.
- Paths, exits, water, snow, rain, caves and interiors look as before. One country room (117097) is also shown, because grass changes everywhere.
- No new shader variant. GPU time before and after is recorded on a street and on open grass, and the laptop's floors do not get slower (Shaders track, FIX.575).

## Validation

Capture rooms: 117089 117088 117078 117711 117097

Same pose, hour and weather, before and after, Forward+ and Mobile. `room_materials_smoke`, the shader input and compile checks.

## Decisions and evidence

- What draws the ground now, with lines: `<storage>/topics/bree-finish/STREET-STUDY.md`, section 3.
- One change instead of three tickets: the same shader, the same pictures.

## Handoff / resume

Updated: 2026-12-22, Europe/Berlin
Commit: feat/bree-ground-716 @ a978989050d0472a2a0d33f450a2322ef5a9f0c9, pushed, not handed over for landing
Implemented: all three parts, only under an open sky. Dirt along real wall and house runs from the kerb's foot, a worn fan at public doors, none at secret ways or closed sides without a wall. Dry, damp and bare patches in grass, earth and sand. A broken join of 1.8 units between grounds, with the stones' relief and grain following it.
Cause of the straight line: the bending noise rarely reaches its nominal 5.8 units. Over a room's side it typically leaves 0.7 from a straight line, 0.34 at 117078 south, and the join itself was a clean 0.3 soft line.
Checks: room_materials_smoke with the map, shader_compile_smoke (headless language only), ground_field_smoke, shader input, colour space, table, fact owner and file size tests pass
Next action: judge the pictures, order ready and not sent in `<storage>/topics/bree-finish/ground-order.txt`
Blockers / unverified: no picture taken, no GPU time measured, Mobile and Forward+ compile not run. The join of room grass with the baked land in the country (117097) may show. Rooms closed to blending in the bake still end on the cell line, and gravel and cobbles across a side are drawn as sand and flags: both need a bake. 117089 has no door in the map data. The black specks on yards were not investigated.
