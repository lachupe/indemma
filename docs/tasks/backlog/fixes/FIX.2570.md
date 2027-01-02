---
id: "FIX.2570"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Shaders"
verification: {"scenario": "No sine hash left in any shader; snow, fire, canopy and horizon patterns compared beside today on Vulkan and OpenGL"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "Contract test forbidding the sine hash in every shader file"
deep_check: "Pictures of roof snow, fire, far canopy and horizon on Vulkan and OpenGL"
---

# FIX.2570 — Six shaders still use the sine hash beside the shared integer hash: replace them and forbid the old one
## Goal and scope

Request: the user, 2027-01-02, after a read-only review of all shaders ("Review shaders code for efficiency compatibility performance and well bullshit. Do they make sense??"): "Files 7 tickets, research deeper on all of them. I am very interested in 1, 2, 4 (?? move not finished to bake?)". This is finding 6 of that review. Reviewed at 3ea7e1d927; nothing was run in Godot.
Outcome: one hash family in the shaders; snow on models, fire, the far canopy and the horizon look the same on every card and far from the origin.
Depends on: none. Part of plan step 5 (H2, S5, F27), which had no ticket.
Constraints: shader track: "Forbidden: ... a second noise or hash beside the shared one". A changed hash changes the pattern: snow patches, flames and canopy blobs move, which is a look change and gets the user's look once. AGENTS principle 2: the only allowed text test is one that forbids an old way across the tree.

Fact and owner: none.

## Acceptance

- `rg 'fract\(sin\('` over every `.gdshader` and `.gdshaderinc` finds nothing, and a contract test keeps it so.
- Each of the six uses reads `cell_hash` or `lattice_hash` of `src/shared/world/shaders/hash_noise.gdshaderinc`.
- One picture each of snow on a roof, a fire, the far canopy and the horizon, on Vulkan and OpenGL, beside today.

## Validation

The new forbidding test in `tests/` beside `tests/test_shader_colour_space.py`; `shader_compile_smoke` on three renderers; the eight pictures.

## Decisions and evidence

The six places at 3ea7e1d927:

| File | Line | Used for |
|---|---|---|
| `src/runtime/world/shaders/palette.gdshaderinc` | 190 | `cover_hash`, under `cover_noise`: snow on every model (`surface_snow`, 2 noises of 4 hashes), frame soil and retaining walls in `palette_opaque.gdshaderinc` |
| `src/runtime/world/shaders/far_canopy.gdshader` | 10 | canopy cells |
| `src/runtime/world/shaders/fire.gdshaderinc` | 20 | `fire_hash` |
| `src/runtime/world/shaders/horizon_relief.gdshaderinc` | 121 | broken band by 24-unit cell |
| `src/runtime/world/shaders/opening_dark.gdshaderinc` | 12 | opening noise |
| `src/runtime/world/shaders/cast_ring.gdshader` | 34 | spark kick by index (small arguments: harmless, changed for the rule) |

Why it is a fault and not taste: the argument of `sin` is the position times 127.1 and 311.7. At a world position of a few thousand units, scaled by 5.3 or 7.3 as in the snow, it reaches millions of radians, where a float steps by 0.25 to 1: the fraction is then mostly rounding, differs between GPU makers, and repeats in blocks. The 12-21 review confirmed it in the house shader (H2, since removed) and the old floor (F5). `palette.gdshaderinc` already holds an integer value noise (`detail_noise`) beside the sine one.

The integer hash is also cheaper: `lattice_hash` gives the four corners of a cell in one call (PERF.279 used it to take the palette from 5,754 to 3,152 operations).

Cost: one short worker session, no bake. Visible: the patterns move once.

## Handoff / resume

Updated: 2027-01-02
Commit: none; research only, read at 3ea7e1d927
Implemented: nothing yet
Validation: none yet
Next action: replace the six, add the forbidding test, order the eight pictures
Blockers / unverified: none
