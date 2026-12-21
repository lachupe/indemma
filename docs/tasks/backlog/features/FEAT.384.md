---
id: "FEAT.384"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.384 — Live shore waves: a GPU shallow-water window round the character on coasts (Graphics > Water: Live)
## Goal and scope

A live shallow-water window around the character on the sea's shores. Waves come in, steepen and break, run up the sand
and drain back. Foam follows the current around rocks, piers and walls, and the sand darkens where the water reached it.
It goes behind a new top tier of Graphics > Water: Plain / Low / High / **Live**. Outside the window, today's water stays:
`sea_waves()`, `sea_surf()` and the flow-map ripples. Rivers keep their flow maps. Lakes and calm reaches get a wake
behind waders at most. We port Reboot16's MIT solver (Kurganov-Petrova finite volume, GPU compute) into our own typed
code; we do not adopt the plugin (no addons).
Study and measurements: [live-shore-waves-study-2026-11-27](../../../reviews/live-shore-waves-study-2026-11-27.md).

Depends on FEAT.377 (`feat/water-ssr`, with FEAT.376) landing first: that branch owns the Water row and the water shaders.
Paths (expected): a new `src/runtime/render/water_live/` (driver, GLSL passes),
`src/runtime/world/shaders/{water.gdshaderinc,water_reach.gdshader,world_terrain.gdshader,sea_surround.gdshader}`,
`src/runtime/render/graphics_settings.gd`, `src/runtime/hud/graphics_dialog.gd`, `project.godot` (shader globals), and a
third-party notices file holding the MIT notice.

## Acceptance

- Window 512² cells at 0.5 m (256 m), two substeps a frame. It recentres by an offset copy when the character is a
  quarter of the window away, with no pop: water volume and a lake at rest survive a shift.
- The live water's edge fades into `sea_waves()` / `sea_surf()` in the outer 30 m. The incoming sea is forced with
  `sea_waves()`'s headings and lengths, so there is no line where the live water ends.
- Muted Tolkien look, readability first. FEAT.376's pale grey-green foam, our sea colours, and no gloss or crest glow
  from the plugin's shading. Nothing shimmers at 60 to 220 m camera distance.
- Live is offered on Forward+ and Mobile only (compute needs a RenderingDevice). It is off by default. Plain, Low and
  High do not change.
- Solver GPU time is at most about 0.3 ms a frame on the test machine's card (measured 0.2 ms in the study).

## Validation

`shader_compile_smoke`, `shader_warmup_smoke`, `graphics_settings_smoke`, and a new headless-GPU test for recentring
(volume within 0.1 %, lake at rest stays still). Off-screen pictures at River Lhun 104394's coast, Grey Havens and a lake
with a wader, by day and night. `perf_tour` on Live against High.

## Decisions and evidence

- Plugin: "Realistic Shoreline & Ocean Waves" v1.0 (Reboot16, MIT code, CC0 Poly Haven assets, 647 MB, 636 MB of it
  assets). Kept unextracted and extracted on the test machine under `keep/asset-library/reboot16-waves/` (sha256
  9e23cca5…e74915b). Never committed.
- Measured on the test machine's GPU (study note): about 0.27 ns a cell a substep at 512² or below, 0.42 ns at 2048².
  The island scene's 2048² x 7 substeps (12.5 ms) agrees with the store's claim of about 28 fps.
- Port as is: `pass_step`, `pass_derived` and `pass_ground`, except that the demo constants (`west_mask` 100-128 cells,
  relaxation zone 80, sponge 60) become push constants or a mask. Rewrite: `pass_boundary` (relaxation where the edge
  lies over deep sea, sponge elsewhere) and the whole GDScript driver (the plugin's is untyped and has a fixed grid).
- Its Gerstner ocean is not taken. FEAT.376's `sea_waves()` is cheaper, colour only, and muted, and the method is
  textbook either way.
- Shading first, with no new mesh: the live height gradient, foam and a thin water film over the swash, read by the
  existing sea and reach shaders. A displaced window mesh comes later, and only if the pictures need it.
- Bed: from `world_near` (the 2 m fine land). Under the world's deep sea, check first whether the fine land holds a
  floor; if not, make a shelf from the distance to dry land (jump flood), 0 to 4.5 m.

## Handoff / resume

Updated: 2026-11-27 CET
Commit: study/live-shore-waves (study only)
Implemented: nothing. Study and plan only.
Validation: solver timings on the test machine (bench probe in its storage/tmp/rsw-bench, upper bounds taken while
other Godots were running).
Next action: wait for FEAT.377 to land, then port the solver and the driver (step 1 of the study's plan). Opus, two or three sessions.
Blockers / unverified: FEAT.377 not landed. ThinkPad iGPU cost not measured. Whether the fine land holds a sea floor under
the world's deep sea is not checked.

## Refresh 2026-12-22

Ready: FEAT.376 and FEAT.377 (water looks and reflections) are on main since 2026-11-27, unverified. "Wait for FEAT.377 to land" is over; start with step 1 of the study's plan.
