---
status: current
checked: 2026-12-17
---
# Shaders: warm-up, compiles in play, baking and packaging

The track for shader compiling at start, in play and on Apply, and for the baked shaders a release ships. It is
written so another session can take it over: start with `tools/status.py brief --topic="Shaders"`, then the ticket
named in its Next. Loading models and rooms is a separate track ([loading](loading-track.md), ADR 0404).

## Topic acceptance

- A warm-cache start compiles no pipeline in play: the long-frame log counts 0 pipelines and 0 kinds drawn but not
  held after the start (PERF.18).
- The held set (`data/render/warm_kinds.json`) is generated from what the game can draw (ADR 0271): every spatial
  shader file is held on the formats it is drawn on, and walk kinds no walk has seen for a while leave it.
- Nothing from earlier play feeds the warm-up: no start reads or writes `user://warm_kinds.json`; a kind drawn but not
  held is a log line and a count, never a per-machine patch.
- The warm-up's scope follows the user's words: the Minimum preset warms the minimal set and keeps it; arch-class
  machines compile the full pack (PERF.132, ADR 0410). A Graphics change that swaps shaders compiles them before they
  show, the old look kept meanwhile; a row's off choices are not compiled at start (PERF.133, ADR 0420).
- Unchanged: no main-thread pause from the warm-up; a start proven warm by its stamp does not hold the world (ADR 0242).
- Forbidden: a recorded golden list of kinds copied by hand; a test that passes by raising a ratchet's ceiling.

## The user's words

- 2026-12-16 (PERF.132): "We nee to find out which shaders are in use and pre-compile all of them. Considering
  possible live graphics change this becomes even more challenging." Scopes: "If its minimal setting startup - do just
  minimal, and keep it this way. If its something like arch our around that - compile the full pack."
- 2026-12-17, the Minimum preset: "Warm the minimal set" (ADR 0410).
- 2026-12-17: "Is there a way to see, if we are still compiling shaders someitmes?" (open, see Ideas).
- 2026-12-17: "Is there a way to speed up shader phase the second time we load the games? It still takes a while
  chdkcing compiled shaders." (open, see Ideas).
- 2026-12-17, Mobile baking: "Bake the Mobile renderer too ... Put it for sure" (PERF.135, ADR 0413).
- 2026-12-17, the Mac: "Why no mac? Can we do it on github?", then after the first run: "Ok, park it. May be I will
  get someone else with a better mac to run this for me. Not now." (PERF.136, parked).
- 2026-12-17, after the land variants waited 35 s behind the tail LET ME IN let run: "Disable the LET ME IN button, just hide it." (ADR 0429)
- 2026-12-17, this track: "Start with that track. Document the track, please. I might want to hand it over to other
  agent later." (PERF.18 with PERF.133 first.)

## Decisions in force

| ADR | What it holds |
|---|---|
| [0242](../adr/0242-a-start-proven-warm-by-its-stamp-does-not-hold-the-world-for-the-shade.md) | a start proven warm by its stamp does not hold the world for the warm-up |
| [0243](../adr/0243-a-first-start-waits-for-the-shipped-kinds-and-its-first-view-kinds-fro.md) | a first start waits for the shipped kinds and its first view's kinds |
| [0269](../adr/0269-releases-bake-forward-shaders-on-vulkan-windows-pinned-to-vulkan.md) | releases bake Forward+ shaders on Vulkan; Windows pinned to Vulkan |
| [0271](../adr/0271-the-held-set-is-generated-from-the-game-s-catalogues-a-kind-drawn-but.md) | the held set is generated from the catalogues; item 3 (stop the per-machine record) done by PERF.126 |
| [0410](../adr/0410-the-minimum-preset-warms-the-minimal-shader-set.md) | the Minimum preset warms the minimal set (warm-up never off by preset) |
| [0419](../adr/0419-every-drawn-shader-kind-compiles-before-the-player-enters-let-me-in-le.md) | every drawn kind compiles before entry, Minimum too; LET ME IN lets the player in early (revises 0243 in part) |
| [0429](../adr/0429-the-let-me-in-button-is-hidden-every-start-waits-for-its-warm-up.md) | the LET ME IN button is hidden; every start waits for its warm-up (the user: "Disable the LET ME IN button, just hide it.") |
| [0420](../adr/0420-a-graphics-row-s-choice-is-a-feature-the-chosen-one-compiles-at-start.md) | a Graphics row's choice is a feature: the chosen one compiles at start, another on Apply behind the old look (revises 0419 in part) |
| 0413 (with PERF.135) | releases bake the Mobile renderer's shaders too |

Facts and owners: `start.held_kinds` (src/runtime/render/shader_warmup.gd:pick), `render.warm_features`
(src/runtime/render/feature_groups.gd:FeatureGroups), `render.shader_files` (no `Shader.new()` under src/),
`release.baked_shaders` (tools/release/packer.py:with_baked, with PERF.135).

## How it works today (2026-12-17)

- **Kinds**: a kind is a material on a vertex format. `data/render/warm_kinds.json` (written by `tools/warm_kinds.sh`)
  ships 122 kinds (69 materials, 19 formats); a start warms about 176 and creates 530-780 pipelines.
- **Scopes** (PERF.132): minimum / laptop / full, per machine and preset; FeatureWarm compiles the engine features in
  use (normal-roughness, SDFGI and the rest) in the background, again after Apply; every drawn kind whose feature is on
  compiles before entry (ADR 0419: a cold Minimum start 235 kinds, 2 left out); LET ME IN lets the player in early and
  the rest compile in the background.
- **CompileWait** is the one owner of "compiled"; FrameBudget scope `render.feature_warm` paces FeatureWarm.
- **Baking** (ADR 0269, 0413): release exports run the shader baker for Forward+ and Mobile on Vulkan; 610 scene
  shaders each. The baker sees only materials saved as resources; the ones code builds at run time (LandBake,
  TuftShader and their twins) are never baked.

## Numbers to beat

| Measure | Value | Source |
|---|---|---|
| Cold full-map load, Forward+, arch | laptop scope 57 s warm-up, worst frame in play 0.15 s; full 28 s / 0.12 s; minimum 29 s / 0.11 s | PERF.132 "Decisions and load test (2026-12-17)" |
| Second start | 12.7 s against 62.6 s cold; about 12 s of it "quiet" waits, not compiles; still marked cold | loading session's runs, PERF.132 |
| What baking saves | cold warm-up 72.2 s plain against 64.5 s baked (about 11 %); the rest is the driver's own compile | PERF.39 (2026-12-06) |
| Baking on later starts | kit.load 1.2 s to 0.06 s; worst walking frame 958 ms to 175 ms | PERF.39 |
| Baked coverage on a walk | 88 scene shaders compiled without baking; 54 still with baking, all built by code | PERF.39 |

## Tickets, in order

| # | Ticket | What | State 2026-12-17 |
|---|---|---|---|
| 1 | PERF.18 (P1) | shader compiles in play: close the warm-up's gaps; acceptance: the warm-cache tour compiles no pipeline after the start | slice 2026-12-16 landed (every shader a file, generated held set); the rest is PERF.126 plus the proof tour |
| 2 | PERF.126 | hold the 17 unheld shader files on the formats their owners draw (owners declare needs), expire walk kinds, stop the per-machine record (ADR 0271 item 3); the ShaderMaker / CompileWait / ResourceMemo re-derive is a follow-up (ticket Handoff) | parts 1 and 2 on branches, in review; part 2 compiles every drawn kind before entry, no tail split (ADR 0419) |
| 3 | PERF.133 | the Graphics rows that swap shaders (water, clouds, atmosphere, land) compile the chosen choice at start and another on Apply behind the old look; land detail stays on LandBake's own warm | on a branch, in review (ADR 0420) |
| 4 | FIX.1183 | shader_warmup_smoke clock_through flake (gate red, intermittent) | open |
| 5 | FEAT.422 | first start: progress instead of a black screen; measure the second start | open; the second-start idea below fits here |
| 6 | FIX.869 | dead tangent leftovers, including the warm-up's carriers | open |
| 7 | PERF.39 | the baker trial: its record still says "do not land"; baking went live with ADR 0269 | close on records with its numbers |
| - | PERF.132 / PERF.135 | features by scope, LET ME IN / Mobile baking | landed or queued; verification |
| - | FIX.996 (P0), FEAT.556 | Intel Mac Radeon start crash; Minimum preset | wait for the tester's Mac |
| - | PERF.136 | Metal-baked shaders from a Mac CI step | parked by the user; branch `perf/macos-shaders-1217` |
| - | FEAT.154, PERF.19 | variant defines advice; what a packed release changes | later |

## Ideas not yet tickets (ask the user before filing)

- **A visible "still compiling" signal**: a line in the frame-time display while pipelines compile, and the long-frame
  log's late count fixed to count compiles after the start. Proposed 2026-12-17, not decided.
- **Faster second start**: the 12 s are mostly quiet waits on kinds the first start left to the tail; warm those in
  the first session's background so the second start is proven warm (ADR 0242). Not decided.

## How to measure

- Cold or warm full-map load per preset on the test machine: `tools/perf_tour.gd` through `tools/headless_gpu_run.sh`
  under `tools/godot_slot.sh`, with a fresh data and cache folder per run (`INDEMMA_TOUR_DATA`), `--preset=NAME`,
  `--legs=east_of_bree`, `--method=forward_plus` or `mobile`; keep the cache folder for the warm run. Wait for no
  package and 10 GB free memory first; one capture-class Godot at a time.
- Traps: `perf_quick.sh --room` crashes in StartupWatch.finish_load (no landmarks; also on main); perf_tour forces a
  cascades row, so the full preset reads as custom and gets the laptop scope.
- Warm-up state per run: the `warm_scope` lines in the data folder's logs; compiles in play: the long-frame log.

## Mac baking (parked)

Run 50046177000 on GitHub's macos-15: Metal works ("Apple Paravirtual device (Apple5)"), the Forward+ export took
73 min and failed some variants with "'sampler' attribute parameter is out of bounds: must be between 0 and 15";
Mobile cancelled after 30 min. To resume on a real Mac: `tools/release/macapp/bake_shaders.sh OUT.pck` with
`GODOT_BIN` set, on branch `perf/macos-shaders-1217`; check the sampler errors and whether the Mac reads the pack.
