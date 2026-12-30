---
id: "PERF.313"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Shader Size (PERF.313)"
verification: {"measurement": "All 17 palette shaders drop by >50% (-1,918 to -3,193 SIMD8 instructions) on Mesa 26.2.7", "scenario": "shader_compile_smoke and variance_smoke pass across Forward+, Mobile and Compatibility with 9-layer detail atlas bound and snow/PBR preserved"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "test_shader_inputs, shader_compile_smoke, variance_smoke, Mesa Intel SIMD8 measurement"
deep_check: "quick_gate --landing, Forward+/Mobile/Compatibility compile, Claude Fable independent review"
review: {"reviewer": "Claude Fable", "model": "fable", "day": "2026-12-30", "sha": "75a8738200fd", "verdict": "land", "check": ["variance_smoke", "shader_compile_smoke"], "measured": "All 17 palette* shaders drop 53.6%-80.3% (-1,918 to -3,193 SIMD8 instructions) on Mesa 26.2.7", "source": "storage/perf/palette-detail-313/fable-review-3.md", "topic": {}, "recorded_by": "unregistered"}
implementers: ["3e448be4-65c3-4445-a648-1f69e19e18bb", "Shader Size (PERF.313)"]
stage: "handed-over"
branch: "perf/313-palette-detail-atlas-1230@06c66ed21d"
worktree: "mume3d-palette-detail"
stage_note: "Added render.palette_detail fact row, assets/render/README.md recipe, and tests/test_palette_detail_atlas.py (62/62 Python tests green); ready to land"
assignment: {"session": "3e448be4-65c3-4445-a648-1f69e19e18bb", "name": "Shader Size (PERF.313)", "machine": "archalpha", "worktree": "mume3d-palette-detail", "branch": "perf/313-palette-detail-atlas-1230@06c66ed21d", "started": "2026-12-30T19:38:35Z"}
---

# PERF.313 — Bake palette surface_detail patterns offline into a Texture2DArray and gate foliage shaders
## Goal and scope

Request: User, 2026-12-29/30: "We still have some HUGE shaders, which take like 20 seconds to compile on the laptop. The count even stops. Can you check shader sizes again?" -> "1 i guess. Alogn with house kit and other session using it on implementation. Start working, use claude fable for review."
Outcome: Gate `surface_detail()` out of foliage/tuft/cutout shaders that never use it, delete dead `DETAIL_PLASTER` (6), and replace the 9 remaining procedural `surface_detail()` patterns (1-5, 7-10) in `palette.gdshaderinc` with a single offline-baked tileable `Texture2DArray` (`assets/render/palette_detail.png`, built by `tools/palette_detail_atlas.py`, bound once via `global uniform sampler2DArray palette_detail`).
Depends on: None (coordinated with House Kit session `Hause Kit Worker` via board messages `efd86ea2ed50` / `9d94f18ada5c` / `0bcf31f4690d`).
Constraints: Keep all `detail_kind` values (1-5, 7-10), `surface_snow()` roof detection (`detail_kind >= 2 && detail_kind <= 4`), `palette_pbr()` roughness/specular/wetness, and Rivendell ashlar/ruin bounds (`course_tile`, `course_depth`, `p.y` range) intact. Keep every shader under the 16 texture-input limit (`tests/test_shader_inputs.py`) without raising any ratchet. No world rebake needed.

## Acceptance

- Foliage/cutout/tuft shaders (`palette_canopy`, `palette_leaf_cards`, `palette_bush_cards`, `palette_cutout`, `tuft`) compile without `surface_detail()` and declare no extra texture input.
- Dead `DETAIL_PLASTER` (6) is removed from `palette.gd` and `palette.gdshaderinc`.
- All 9 active `detail_kind` patterns (1-5, 7-10) sample an offline-baked tileable `Texture2DArray` (`palette_detail`), preserving their visual patterns, `surface_snow()` roof detection, `palette_pbr()` roughness/wetness, and Rivendell ashlar/ruin bounds.
- Every one of the 17 `palette*` shaders drops by >50% (−1,918 to −3,193 SIMD8 instructions) on Mesa 26.2.7 Intel compiler.
- `tests/shader_compile_smoke.gd` (Forward+, Mobile, Compatibility), `tests/variance_smoke.gd`, `tests/test_shader_inputs.py`, and `tools/quick_gate.sh --landing` pass.

## Validation

- Fast: `tests/test_shader_inputs.py`, `tests/test_tangent_free_shaders.py`, `tests/shader_compile_smoke.gd`, `tests/variance_smoke.gd`, Mesa Intel SIMD8 measurement across all 17 palette shaders.
- Deep: `tools/quick_gate.sh --landing`, all three renderers shader compile, and Claude Fable independent review.

## Decisions and evidence

- Coordinated with House Kit (`Hause Kit Worker`, board messages `efd86ea2ed50`, `9d94f18ada5c`, `0bcf31f4690d`).
- Claude Fable reviews (`storage/perf/palette-detail-313/fable-review.md`, `fable-review-2.md`, `fable-review-3.md`): final verdict **LAND** at `75a8738200`. Final implementation commits native `2d_array_texture` `assets/render/palette_detail.png.import` (`uid://c6lnbt2r7humh`, lossless, 9 slices, mipmaps), binds `palette_detail` directly in `project.godot` `[shader_globals]` (zero `static_var` or `blocking_load` in `palette.gd`), asserts the 9-layer 256px `TextureLayered` + `ProjectSettings` binding in `tests/variance_smoke.gd`, preserves roof far-fade `0.95`/`0.96`, packs rock strata + gloss grain + paving grain/flagstones + masonry mortar into RGB channels, fixes paving side projection & 2D timber projection with `+0.001` tie-break, unifies ashlar seed `19`, and removes comments from `palette_cutout.gdshader`. Follow-up noted by Fable: facts/provenance row for the generated atlas, 3x4 ashlar tone repeat on untiled kind-9 walls, and launcher export log check.
- Measured on Mesa 26.2.7 Intel compiler (Mobile, `tools/shader_size/togl.py`):
  - `frame_soil`: 5,276 -> 2,217 (-3,059, -58.0%)
  - `cave_shell_top`: 5,062 -> 2,347 (-2,715, -53.6%)
  - `palette_bush_cards`: 4,794 -> 1,601 (-3,193, -66.6%)
  - `palette_scan_cut`: 4,784 -> 1,729 (-3,055, -63.9%)
  - `palette_scan`: 4,782 -> 1,727 (-3,055, -63.9%)
  - `palette_leaf_cards`: 4,719 -> 1,526 (-3,193, -67.7%)
  - `palette_cut`: 4,654 -> 1,590 (-3,064, -65.8%)
  - `palette_held`: 4,652 -> 1,588 (-3,064, -65.9%)
  - `palette`: 4,652 -> 1,588 (-3,064, -65.9%)
  - `palette_both`: 4,581 -> 1,505 (-3,076, -67.1%)
  - `palette_canopy`: 4,430 -> 1,237 (-3,193, -72.1%)
  - `way_piece`: 4,076 -> 1,195 (-2,881, -70.7%)
  - `palette_cutout`: 4,036 -> 922 (-3,114, -77.2%)
  - `rock_mass`: 3,885 -> 1,006 (-2,879, -74.1%)
  - `palette_fade`: 3,591 -> 707 (-2,884, -80.3%)
  - `palette_shell`: 3,589 -> 707 (-2,882, -80.3%)
  - `tuft`: 3,160 -> 1,242 (-1,918, -60.7%)

## Handoff / resume

Updated: 2026-12-30T17:16+01:00
Commit: perf/313-palette-detail-atlas-1230 @ 75a8738200
Implemented: Offline 256x256x9 lossless CompressedTexture2DArray (`assets/render/palette_detail.png` + `.import`, built by `tools/palette_detail_atlas.py`) bound directly via `project.godot` `[shader_globals]`, `PALETTE_NO_DETAIL` gating on 5 foliage/tuft/cutout shaders, dead `DETAIL_PLASTER` (6) removal, RGB-packed rock/paving/masonry channels, and `variance_smoke` binding check.
Validation: `tools/quick_gate.sh --landing` PASSED on `75a8738200` (6/6 Godot smokes: `scripts_compile_smoke`, `shader_compile_smoke`, `architecture_smoke`, `overlay_source_smoke`, `warm_kinds_smoke`, `variance_smoke`; 28/28 Python modules; 0 ruff/gdlint findings). Mesa 26.2.7 SIMD8 drop -53.6% to -80.3% across all 17 palette shaders. Claude Fable independent review verdict: LAND (`storage/perf/palette-detail-313/fable-review-3.md`). No world bake required.
Next action: Coordinator lands `perf/313-palette-detail-atlas-1230 @ 75a8738200`.
Blockers / unverified: None (non-blocking visual capture recommended before release).

## Independent review 2026-12-30 · 75a8738200fd · Claude Fable

- reviewer: Claude Fable
- model: fable
- day: 2026-12-30
- sha: 75a8738200fd
- verdict: land
- check: variance_smoke, shader_compile_smoke
- measured: All 17 palette* shaders drop 53.6%-80.3% (-1,918 to -3,193 SIMD8 instructions) on Mesa 26.2.7
- source: storage/perf/palette-detail-313/fable-review-3.md
- recorded_by: unregistered
