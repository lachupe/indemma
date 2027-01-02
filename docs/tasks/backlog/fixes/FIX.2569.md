---
id: "FIX.2569"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Place pictures and far levels byte-equal before and after"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "Contract test: no land geometry function defined twice, no bake-only file under src/shared"
deep_check: "Byte comparison of land_place.bin and the far levels against the previous bake"
track: "Shaders"
---

# FIX.2569 — The bake's painter still carries the old runtime land vertex file: one shared geometry include, dead runtime code out of the bake
## Goal and scope

Request: the user, 2027-01-02, after a read-only review of all shaders ("Review shaders code for efficiency compatibility performance and well bullshit. Do they make sense??"): "Files 7 tickets, research deeper on all of them. I am very interested in 1, 2, 4 (?? move not finished to bake?)". This is finding 4 of that review. Reviewed at 3ea7e1d927; nothing was run in Godot.
Outcome: the land's geometry rules exist once, read by the bake's painter and by the game; the bake folder holds no code that only the game could run.
Depends on: goes with a bake, never alone (see Constraints).
Constraints: BAKE IS EXPENSIVE (the user, 2026-12-30): `bake/land_painter/land_vertex.gdshaderinc` and `world_terrain_body.gdshaderinc` are hashed in `data/world/manifest.json` (lines 65336-65349) and listed in `bake/folders.json`, so any edit, even one that changes no output, makes the land steps run again. ADR 0553. AGENTS principle 1 ("never leave two systems side by side").

Fact and owner: `docs/contracts/facts.json` names `bake/land_painter/land_vertex.gdshaderinc` as owner of several land facts (lines 7199-7331, among them `CUT_RADIUS`); the rows move with the code.

## Acceptance

- One file under `src/shared/world/shaders/` holds the shared geometry (heights, cliff split, cut bits, face kinds, footprints); both land vertex stages include it; neither repeats a function of it.
- No line in `bake/land_painter/` sits under `#ifndef LAND_BAKE` or `LAND_LIT`; the other shared shader files that switch on `LAND_BAKE` are checked for the same leftover.
- The place pictures and far levels the bake writes are byte-equal before and after.
- Shader files only the bake includes live under `bake/`; `src/shared/world/shaders/` holds only what a game shader and a bake shader both include.
- A contract test forbids a function of the shared file being defined anywhere else.

## Validation

The land steps' own verify in the package; a byte comparison of `data/world/land_place.bin` and the far levels against the previous bake; `tests/test_land_shader.py`, `land_place_smoke`, `shader_compile_smoke`.

## Decisions and evidence

Answer to the user's "move not finished to bake?": yes, on the bake's side. PERF.216 (2026-12-24 to 26, ADR 0553) moved the painter into the bake and wrote a new display shader for the game; its commit says so: "copies of the vertex part and of the light". The original file stayed in the bake folder whole, with the game's code still in it.

Measured at 3ea7e1d927:
- `bake/land_painter/land_vertex.gdshaderinc` 619 lines, `src/runtime/world/shaders/land_vertex.gdshaderinc` 579 lines, 443 lines identical. 25 functions exist in both (among them `split_height`, `corner_heights`, `ring0_snap`, `snap_quad`, `snap_line`, `footprint_keeps`, `footprint_sunk`, `face_kind_at`, `land_height`, `tri_lerp`); 3 only in the bake (`land_country`, `land_owned_cell`, `ring0_height`), 1 only in the game (`sight_at`).
- Both painter shaders define `LAND_BAKE` (`world_terrain_bake.gdshader`, `land_tone.gdshader`; the only users, `bake/steps/far_tiles.gd:3-5`). In the bake's copy 149 lines sit under `#ifndef LAND_BAKE` (lines 349-482 the vertex snapping, 545-557 the footprints, plus the `LAND_LIT` and unshaded render modes at the top): no shader compiles them. The painter's fragment (`world_terrain_body.gdshaderinc`, 704 lines) has no such block; its switches are `LAND_TONE` and the surface kinds.
- Five files under `src/shared/world/shaders/` are shared in name only: `land_finish.gdshaderinc` (446 lines), `mountain_rock.gdshaderinc` (294), `ground_pictures.gdshaderinc` (196), `road_stones.gdshaderinc` (453) and `land_way.gdshaderinc` (60) are included by the bake's painter and tile shaders and by no shader the game draws. They ship with the game (`src/` is exported) and nothing there compiles them. In `land_finish.gdshaderinc` 136 lines sit under `#ifndef LAND_BAKE`, and 36 in `ground_cover.gdshaderinc` (that one the game does use): the first group is dead everywhere. They belong in `bake/land_painter/`, or the folder rule (`src/shared` = read by both) is wrong for them.
- The bake is excluded from the shipped game (`export_presets.cfg` `exclude_filter`: `bake/*`), so nothing of this reaches a player; the cost is a second place where a geometry rule can be changed.

Why it matters: the painter draws the place pictures on the painter's idea of the land's height and cliff split, the game lays them on its own. Today they agree because the text is the same. A fix to `split_height` made in one copy moves cliffs in the game and leaves their paint where it was, or the reverse, and no check compares the two.

The other direction (does the game still do what the bake should?) is answered in PERF.331: what is left per pixel is detail finer than the pictures can hold under the 95,000,000 byte cap, with two candidates listed there.

What it costs: code change about one worker session. On screen nothing changes. The land steps (far tiles and place pictures) rerun in the next package that carries it; the step's minutes are to be read from the last package's `steps.log` and stated in the hand-over. It must never be merged into a running package.

## Handoff / resume

Updated: 2027-01-02
Commit: none; research only, read at 3ea7e1d927
Implemented: nothing yet
Validation: none yet
Next action: list the 25 shared functions by what each stage needs, draft the shared include, and read the land steps' minutes from the last package log
Blockers / unverified: the rebake minutes are not looked up yet; waits for a planned bake
