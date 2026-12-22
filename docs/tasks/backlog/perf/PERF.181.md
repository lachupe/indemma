---
id: "PERF.181"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Shaders track"
topic_plan: "docs/plan/shader-track.md"
verification: {"visual": "The rock floor of room 5615 before and after, the same view, for the user's look; ns per pixel of the rock floor on the weak chip and the RTX before and after"}
fast_check: "shader_compile_smoke on the three renderers"
deep_check: "5615 picture pair for the user's look; glbench before and after"
implementers: ["6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "Shaders track"]
stage: "in-progress"
branch: "perf/181-rock-floor-1222"
worktree: "mume3d-rock-181"
stage_note: "Worker on PERF.191's tip; lands after FEAT.716 (agreed with Graphics 05:43)"
assignment: {"session": "6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "name": "Shaders track", "machine": "archalpha", "worktree": "mume3d-rock-181", "branch": "perf/181-rock-floor-1222", "started": "2026-12-22T04:44:23Z"}
---

# PERF.181 — Rock floor: 55 noises a pixel replaced by a precomputed tiling layer in the ground arrays
## Goal and scope

Request: The user, 2026-12-22, verbatim, relayed by the session "Shader" to the Shaders track: "55 noise calculations per pixel. Mmmm, may this be simplified or pre-calculated somehow?" and "If needed run highest effort levels, if needed ultracode - make sure you eradicate silly, stupid, unnecessary and slow things out of our shaders. Make sure to analyse them from two perspectives - slow, minimal settings laptops and normal big desktops. May be we need two versions of shaders, if needed. And then put them all together to be warmed up and precompiled properly!"
Outcome: the rock floor's rock_floor() (new since FIX.1242, 19 December) computes 55 noises a pixel; it is replaced by a precomputed
tiling texture (height, normal, tone) kept as a layer in the ground arrays, so the floor costs a few texture reads and no new texture
input (ADR 0465: at most 16). The scanned rock picture already laid over it stays.
Depends on: the floor dead-code cuts (terrain_land without river, gravel and sea-bottom code; terrain's stone copies, the Shaders
track's cleanup "A"); FEAT.716 of the session "Graphics" changes terrain_body too: agree the order with them.
Constraints: one noise and hash (topic acceptance); the user's look: a before and after picture of room 5615.

Fact and owner: `tools/facts.py who rock_floor` (the floor shaders and the ground arrays' builder).

## Acceptance

- rock_floor() reads a precomputed layer: noises a pixel 55 -> 0 for the rock; instructions and compile time of the floor pipelines
  before and after (the audit's scripts, <storage>/topics/shader-audit-1222/scripts/).
- The ground arrays gain one layer, built by the tool that builds them, never by hand; no new sampler.
- A before and after picture of 5615 for the user's look; GPU time of the floor at 5615 on the laptop before and after.

## Validation

Fast: ground array tests, shader_compile_smoke. Deep: 5615 pictures and GPU time in the Shaders track's laptop batch.

Capture rooms: 5615

## Decisions and evidence

- 2026-12-22: the user's question (above); approach from the session "Shader". Filed by the Shaders track.

## Note 2026-12-22

Branch perf/181-rock-floor-1222 @ d11b362b74 (on PERF.191's tip 76d710a063; lands after FEAT.716). Design (c), one prepared noise tile: assets/noise/fbm_tile.png from tools/fbm_tile.py (shared cell_hash), a material uniform bound by MapTerrain.ground_material, the one maker of floor materials (cross-tree forbid in tests/test_fbm_tile.py). rock_floor: 6 tile reads, one log2 a pixel, grit and slope only where detail_fade > 0; no noise() call (55 -> 0). Weak chip (design bench, before round 3's L7): 16.6 -> 4.3 ns/px near, 12.1 -> 4.3 far. landing_kind: runtime code only, no bake. Reviews: r1 FIX FIRST (<storage>/topics/shaders-1221/181-review-r1.md), fixed; r2 fresh xhigh LAND, Godot smokes may run (<storage>/topics/shaders-1221/181-review-r2.md), its M1/M2/L3/L5/L7 fixed in d11b362b74. Open: the ticket's wording (title, acceptance line 2: no ground-array layer, one new material sampler), asked of Shader; the Godot runs after the bake (import, shader_compile_smoke x3, rock_floor_detail_smoke incl. the white-tile check, room_materials_smoke, the 5615 pairs, weak-chip and RTX numbers); follow-up PERF.203 (the plates' Voronoi).
