---
id: "FIX.1057"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1057 — Mouth frames' rock tone is a copy of the land palette's rock colour (MouthFrame.ROCK_TONE)
## Goal and scope

`src/runtime/rooms/mouth_frame.gd` holds `ROCK_TONE` (0.384, 0.384, 0.369), a hand copy of the land palette's `rock_color`
(`bake/land_inputs.py` PALETTE, shipped in `land_inputs.bin`, read by `LandInputsFile.palette`). A change of the palette's rock leaves
the cave mouths' frames in the old grey. `MouthFrame.tone_of()` is called from `cave_mouth.gd` and `portal_icon.gd` with catalogue and
overlay only, no handle on the bake folder's `LandInputsFile`, so reading the palette there means threading the land inputs (or a
palette holder) to those callers: not a small change inside PERF.62 piece A.

Fact and owner: land.palette (bake/land_inputs.py:palette); MouthFrame.ROCK_TONE is a copy of its rock colour.

## Acceptance

- `MouthFrame.tone_of()` takes the region-less rock from the land palette the bake shipped; `ROCK_TONE` deleted.
- A forbid row on land.palette: no colour literal copying the palette's rock in `src/`.

## Validation

tests/cave_mouths_smoke.gd (tones stay within MUTED_MOST) with the palette read from a made-up LandInputsFile.

## Decisions and evidence

Found by PERF.62 worker B4 (2026-12-10) while moving the palette into land_inputs.bin; B5 judged it not a small change (the callers
hold no LandInputsFile).

## Handoff / resume

Updated: 2026-12-10
Commit: fix/1057-rock-tone
Implemented: LandInputsFile.of(catalogue) is the one opener of land_inputs.bin for a map, held in the catalogue's memo and read once
per map load (on the loader's thread through WorldTerrain.land_pictures(surface, catalogue)); WorldTerrain takes that same object and
binds the palette from it. LandInputsFile.rock_of(catalogue) gives the palette's region-less rock; MouthFrame.tone_of() and MapTerrain's
cliff rock read it, MouthFrame.ROCK_TONE and MapTerrain.CLIFF_ROCK deleted. The horizon relief's rock, high rock and snow are uniforms
bound from the palette (LandBind.colours() in HorizonView.build(); the instance surround copies them), its constants deleted; the land
shader's rock, high rock and snow uniforms lost their defaults. A missing file is one error line per map load naming bake/land_inputs.py,
the rock then black. Made-up maps read a made-up land_inputs.bin the test fixture writes into their bake folder (BakedFixture: the
unbaked folder, the ways and baked folders); the demo studio's map holds the game's bake folder's file (LandInputsFile.of_folder()).
land.palette forbids the rock, high rock and snow literals in src/ (facts.py now scans .gdshader and .gdshaderinc too) and
LandInputsFile.open() outside its file in src/ and tools/.
Validation: tests/test_fact_owners.py, tests/test_land_inputs.py, tests/test_cover_forbid.py, tests/test_tangent_free_shaders.py pass;
Godot smokes not run yet (cave_mouths_smoke, scripts_compile_smoke, architecture_smoke, terrain_smoke, drawn_ground_smoke,
sea_colour_smoke, entrances_smoke, local_spaces_synthetic_smoke, demo_studio_smoke, horizon_smoke, far_ring_smoke).
Next action: run the smokes, land.
Blockers / unverified: none known; shaders not compiled yet.
