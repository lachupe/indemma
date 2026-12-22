---
id: "FEAT.148"
kind: "feature"
status: "done"
priority: "P1"
area: "performance/memory"
legacy_id: "FEAT.148"
owner: "unassigned"
closed: "2026-11-03"
---

# FEAT.148 — PERF M1: model textures VRAM-compressed with mipmaps

## Triage 2026-10-29

Priority P2 -> P1 2026-10-29: laptop: cheap, specified, no dependency. (planner, mume3d-knowledge proposals/plan-2026-10-29/TRIAGE.md section 4; not contradicted by critic-tickets).

## Goal and scope

Type: task. Depends on: none. From FEAT.136 (review 2026-10-28, performance), item M1 of
`mume3d-knowledge/proposals/review-2026-10-28/specs/PERF-memory.md` (memory first for the laptop).

One rule, one owner: a picture a `.glb` names imports VRAM-compressed with mipmaps, and as a normal map where the
`.glb` uses it as one. The owner is a new `tools/texture_imports.py`; `character_tiers.py` (FEAT.102) imports its
`compress_pictures()` instead of its own copy. About 4x less texture memory for every model drawn. About 6 hours plus
import time; the store hand-over goes to the integrator.

## Acceptance

As the spec's M1 steps and risks say: every model picture imported compressed with mipmaps, normal maps marked; a
rule test over the import settings; the look checked where the spec asks; nothing in "Must not touch" changed.

## Validation

The spec's measurement (texture memory before and after); `tools/quick_gate.sh`; GPU runs only with the
coordinator's OK, no `--shot` unless the user asks.

## Decisions and evidence

Spec: `mume3d-knowledge/proposals/review-2026-10-28/specs/PERF-memory.md` §M1 (and §0 for the choice and the review's corrections).

## Handoff / resume

Updated: 2026-11-03
Commit: on main since 2026-10-29 (648623a25, aa00cc8f5, 9aa4e9c37; store 447fbd7d); status set to done 2026-11-03
Done: model textures VRAM-compressed with mipmaps, and Graphics > Full-quality textures
Implemented: tools/texture_imports.py (check/fix, compress_pictures, normal maps via normalTexture -> textures[].source -> images[].name);
character_tiers.py uses it (own copy deleted); tests/test_texture_imports.py (own tree + the shipped assets, skips without the store);
`fix` run over assets/ and re-imported on the desktop (headless import 2 min 51 s after the first 5 min cache refresh).
Store files changed: 2749 `.import` files (842 with compress/normal_map=1), no picture or .glb byte; only 1 of them is tracked in git
(assets/doors/meshy/Statuary_Door_Meshy_Image_0.jpg.import, in this commit); the other 2748 live in the store packs
(`tools/store.sh check` lists the packs; largest: texture_variants/meshy low, creatures, props/meshy-rustic). The integrator pushes them.
`texture_imports.py check` now reports 0; 215 warnings are pictures the glob finds but their .glb does not name (prefix collisions, a stale Duck/Songbird picture).
Measurement (desktop RTX 3060 Ti, Xvfb, mobile, render_probe --mode=igpu, 3 runs, median of phase medians; MB texture / video memory):
v1_bree 2196 -> 602 / 2364 -> 775; v5_fps_town 1670 -> 472 / 1839 -> 649; walk20 1670 -> 472 / 1839 -> 641; v3_forest 2133 -> 558 / 2299 -> 719.
Spread before v1_bree 2182-2572 (over 5 %, a load-timing effect; the other phases are tight). vp_gpu_ms p50 4.5-8.8 before, 4.3-5.4 after (p95 not worse beyond noise except v1_bree 9.9 -> 12.9).
Validation: quick_gate PASSED; 5 rustic .glb loaded after import: albedo compressed with mipmaps, normal maps RGTC with mipmaps.
Full-quality textures (user, 2026-10-29: look accepted; option A): Graphics > Full-quality textures, off by default; on, src/runtime/render/full_textures.gd (a ResourceFormatLoader installed once by ModelTextures.resolve(), in front of Godot's, reads the .import's source_file and builds an uncompressed picture with mipmaps; no source or no .glb beside it -> Godot's compressed one, one warning); restart needed (the dialog says so). Measured on (1 run, igpu): tmem v1_bree 2349, v5_fps_town 1670, walk20 1670, v3_forest 2135 MB = the 'before'. Test: tests/full_textures_smoke.gd.
Next action: the user looks at Bree's market and a first-person rustic prop before landing; integrator pushes store packs; web/Compatibility without S3TC decompresses at load (project setting not touched).
Blockers / unverified: no pictures taken (BC blocks on colour maps close up, normal maps, UI untouched); laptop import time unknown.
Proposed TODO / changelog text: FEAT.148 done: model pictures VRAM-compressed with mipmaps, normal maps marked; about 3.7x less texture memory.
