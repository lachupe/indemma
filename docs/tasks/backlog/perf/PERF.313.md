---
id: "PERF.313"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "All 17 palette shaders drop by ~3000+ SIMD8 instructions on Mesa Intel compiler", "test": "shader_compile_smoke and variance_smoke pass with detail_kind snow and PBR behaviour preserved"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "shader_compile_smoke, variance_smoke, test_shader_inputs, Mesa Intel SIMD8 measurement across all 17 palette shaders"
deep_check: "All three renderers (Forward+, Mobile, Compatibility) shader compile + Claude Fable independent review"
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
- Every one of the 17 `palette*` shaders drops by ~2,800-3,200 SIMD8 instructions on Mesa 26.2.7 Intel compiler.
- `tests/shader_compile_smoke.gd` (Forward+, Mobile, Compatibility), `tests/variance_smoke.gd`, `tests/test_shader_inputs.py`, and `tools/quick_gate.sh --landing` pass.

## Validation

- Fast: `tests/test_shader_inputs.py`, `tests/test_tangent_free_shaders.py`, `tests/shader_compile_smoke.gd`, `tests/variance_smoke.gd`, Mesa Intel SIMD8 measurement across all 17 palette shaders.
- Deep: `tools/quick_gate.sh --landing`, all three renderers shader compile, and Claude Fable independent review.

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
