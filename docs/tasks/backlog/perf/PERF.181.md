---
id: "PERF.181"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
topic_plan: "docs/plan/shader-track.md"
verification: {"visual": "The rock floor of room 5615 before and after, the same view, for the user's look; ns per pixel of the rock floor on the weak chip and the RTX before and after"}
fast_check: "shader_compile_smoke on the three renderers"
deep_check: "5615 picture pair for the user's look; glbench before and after"
implementers: ["6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "Shader", "Shaders track", "a0f3e61f-8aa3-52d3-afe6-f36ffda03312"]
landed: "770b303793ed 2026-12-24"
landed_work: "ec19341589c5"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# PERF.181 — Rock floor: 55 noises a pixel replaced by one prepared noise tile
## Goal and scope

Request: The user, 2026-12-22, verbatim, relayed by the session "Shader" to the Shaders track: "55 noise calculations per pixel. Mmmm, may this be simplified or pre-calculated somehow?" and "If needed run highest effort levels, if needed ultracode - make sure you eradicate silly, stupid, unnecessary and slow things out of our shaders. Make sure to analyse them from two perspectives - slow, minimal settings laptops and normal big desktops. May be we need two versions of shaders, if needed. And then put them all together to be warmed up and precompiled properly!"
Outcome: the rock floor's rock_floor() (new since FIX.1242, 19 December) computes 55 noises a pixel; it is replaced by one prepared
noise tile (assets/noise/fbm_tile.png: the noise, its gradient and a second noise, built by tools/fbm_tile.py from the shared
cell_hash, never by hand), bound by MapTerrain.ground_material on every floor material, so the floor costs a few texture reads: one new
material sampler on the two floor shaders (ADR 0465: at most 16 texture inputs; terrain_land 6, terrain 4). The scanned rock picture
already laid over it stays. (Changed from "a layer in the ground arrays, no new sampler" with the OK of the session "Shader", 2026-12-22;
see Decisions.)
Depends on: the floor dead-code cuts (terrain_land without river, gravel and sea-bottom code; terrain's stone copies, the Shaders
track's cleanup "A"); FEAT.716 of the session "Graphics" changes terrain_body too: agree the order with them.
Constraints: one noise and hash (topic acceptance); the user's look: a before and after picture of room 5615.

Fact and owner: ground.rock_floor (owner terrain_body.gdshaderinc:rock_floor; the tile bound by src/runtime/rooms/map_terrain.gd:ground_material).

## Acceptance

- rock_floor() reads a precomputed layer: noises a pixel 55 -> 0 for the rock; instructions and compile time of the floor pipelines
  before and after (the audit's scripts, <storage>/topics/shader-audit-1222/scripts/).
- One prepared noise tile, built by tools/fbm_tile.py from the shared cell_hash, never by hand; one new material sampler on the two floor shaders, bound by the one maker of floor materials.
- Before and after pictures for the user's look, in one folder `for-user/` with one line on what to judge: room 5615 at play distance and from above, and one large cave or hall floor (repetition shows on a large area first); GPU time of the floor at 5615 on the laptop before and after.

## Validation

Fast: ground array tests, shader_compile_smoke. Deep: 5615 pictures and GPU time in the Shaders track's laptop batch.

Capture rooms: 5615

## Decisions and evidence

- 2026-12-22: the user's question (above); approach from the session "Shader". Filed by the Shaders track.

## Note 2026-12-22

Branch perf/181-rock-floor-1222 @ d11b362b74 (on PERF.191's tip 76d710a063; lands after FEAT.716). Design (c), one prepared noise tile: assets/noise/fbm_tile.png from tools/fbm_tile.py (shared cell_hash), a material uniform bound by MapTerrain.ground_material, the one maker of floor materials (cross-tree forbid in tests/test_fbm_tile.py). rock_floor: 6 tile reads, one log2 a pixel, grit and slope only where detail_fade > 0; no noise() call (55 -> 0). Weak chip (design bench, before round 3's L7): 16.6 -> 4.3 ns/px near, 12.1 -> 4.3 far. landing_kind: runtime code only, no bake. Reviews: r1 FIX FIRST (<storage>/topics/shaders-1221/181-review-r1.md), fixed; r2 fresh xhigh LAND, Godot smokes may run (<storage>/topics/shaders-1221/181-review-r2.md), its M1/M2/L3/L5/L7 fixed in d11b362b74. Open: the ticket's wording (title, acceptance line 2: no ground-array layer, one new material sampler), asked of Shader; the Godot runs after the bake (import, shader_compile_smoke x3, rock_floor_detail_smoke incl. the white-tile check, room_materials_smoke, the 5615 pairs, weak-chip and RTX numbers); follow-up PERF.203 (the plates' Voronoi).

## Decision 2026-12-22: the design changed (one prepared tile, not a ground-array layer)

- The design round (<storage>/topics/shaders-1221/181-design.md) rejected the ground-array layer: Compatibility has no ground arrays, the store dependence leaves a flat rock without them, the plates repeat, and a ground layer wakes the bake. It chose one prepared noise tile; review r1 then moved it from a project global to a material uniform bound by one maker (the launcher export packs a fixed list).
- The session "Shader", 2026-12-22 07:2x, verbatim: "OK on PERF.181 in its present form: one prepared noise tile, one new material sampler on the two floor shaders, no project global. I looked at the previews: same character, no repetition I can see near or far. It is what the user asked ("may this be simplified or pre-calculated somehow?"), so reword the title and acceptance as you propose and keep his words in the ticket." and "It still waits for his look. For that: 5615 before and after at play distance and from above, plus one large cave or hall floor, since repetition shows on a large area first. Put the pair in one folder, 'for-user/', with one line on what to judge."

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
