---
id: "PERF.39"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.39 — Shader baker trial: export with baked shaders, measure the cold-start stalls left
Depends on: PERF.18 (the warm-up's gaps)
## Goal and scope

Godot 4.5+ can bake shaders at export (export option, Forward+ and Mobile only), so a first start compiles no shader
source for the shaders the export contains: the `.gdshader` files and the materials of imported kits. Measured on arch
on 2026-11-27 (docs/perf/godot-features-study-2026-11-27.md, section 3): with empty caches the walk from 1578 into Bree
has one 27.2 s frame (`kit.load`, the main thread blocked while a kit's materials compiled) with the warm-up off, and
9.7 s with the warm-up on (default), after a 115.8 s warm-up; with warm caches the worst frame is 1.0 s. This ticket
measures how much of that the baker removes, before anything else is built on it.

Owned paths: `export_presets.cfg` (the Linux probe preset only), `tools/export_bench.sh`.

## Acceptance

- The Linux probe preset exports with the shader baker on.
- `tools/long_frames_probe.gd` walks (cold caches, warm-up off and on) run against the export on arch and the laptop,
  with the same arguments as the study; the table of worst frame, `kit.load` time and warm-up seconds, baked against
  not baked, is written into this ticket.
- A recommendation: keep the baker for releases or not; and whether the code-made material kinds (MaterialLibrary
  feature combinations, see-through and faded twins) should be written out as resources at export so the baker finds them.
- Web/Compatibility unchanged (the baker does not apply there).

## Validation

The probe runs named above, off screen (`tools/headless_gpu_run.sh --display=xvfb` on arch; Mobile on the laptop's
iGPU, short runs only); `tools/quick_gate.sh`. NO SLOT is incomplete, never a pass.

## Decisions and evidence

Study: docs/perf/godot-features-study-2026-11-27.md section 3; raw logs `storage/gf5/lf_*` on arch.
The baker does not remove the driver's pipeline builds; ubershaders and the pipeline cache cover those.
It helps only exported builds, not `run.sh` runs.

### 2026-12-04: slice of PERF.50 (blocked frame time under 15 ms)

Part of PERF.50 (one frame budget, a long-frame breaker, a ratchet); the C++ client engine is on hold, so this is the route. Priority raised to P1. Follows its parent in PERF.50's order.
The user, 2026-12-04 ~19:50: "About the C++ engine, lets no push this right now. Points: * transcript stays an issue * keybinds are ugly * networking is in c++ already, client directly should not have any issues, i guess? * engine in C++ will requre a rewrite in case we manage to go web, right? webassembly wont work, right? So, we got to focus on frame time, async processing and similar things. Frame time may be high, but blocked frame time must be below 15ms or so. If we will not manage to get that - then we need C++ engine etc. Write everything down in tickets (update PERF tickets), align with laptop and second agent on arch. Push for stabilization, but we shall place this topic higher on priority list." Earlier: "Player keypresses MUST be processed instantly."

### 2026-12-04: laptop trial, baked against plain (Mobile, Intel Arc iGPU)

**How it ran.** Branch `perf/39-baker-trial`. A new preset `Linux probe baked` (the `Linux probe` preset plus
`shader_baker/enabled=true`); the `Linux probe` preset and the release presets are unchanged. `tools/export_bench.sh
--baked=forward_plus|mobile <out>` exports it. The baker needs a rendering device and bakes for the renderer the exporting
editor runs (it hashes the live renderer into its cache key), so that export is not `--headless`: it runs under Xvfb
(DISPLAY and WAYLAND_DISPLAY unset) with `--rendering-driver vulkan --rendering-method mobile`. Under Xvfb Mesa's Intel
Vulkan has no DRI3, so the exporting editor came up on llvmpipe. That is fine for baking: the baked files are SPIR-V that
Godot compiles itself, not driver code. The baker ran 442 steps and took about 2 minutes. The laptop has no
`libmumecore_godot.so` (no indemma-libs checkout), and both exports failed on it. `native/mumecore_godot.gdextension` was
set aside in the worktree for both exports (not committed), so the plain and baked packs hold the same files apart from
the baked shaders.

The walk: the export's binary through `override.cfg` (ExportRunner), `--script=res://tools/long_frames_probe.gd
--map=<the store's map> --start=local:1578 --places=bree --warm-up=off|on`, Mobile on Vulkan on the iGPU (Intel Graphics
ARL), off screen in cage's headless backend on renderD128 (as `tools/headless_gpu_run.sh` does; the export cannot be
given `--path`). The study's job script (named in the study) was not found on arch any more, so these are the study's arguments
as its text gives them (start 1578, Bree, 964 frames). They are not copied from its script. Cold means an empty
XDG_DATA_HOME (user://: Godot's shader cache and Vulkan pipeline cache) and an empty XDG_CACHE_HOME/MESA_SHADER_CACHE_DIR.
Warm means the same folders again. There is one run of each and no repeats. With the laptop's default settings
(no renderer.cfg) at 1280x720, the laptop's frames are slow anyway (median 70 to 200 ms). Compare the rows with each
other, not with arch. Raw logs: `storage/perf39/` on the laptop (`runs/<name>/godot.log`, `startup.jsonl`, `meta.txt`;
the runner `run_walk.sh`, `seq.sh`, `table.py`).

| Run | Load ms | Settled ms | Worst start frame ms | Pipelines at start | Warm-up kinds / held view ms | Walk worst ms (owner) | Walk median ms | Frames >1 s | Walk pipelines | kit.load worst / sum ms |
|---|---|---|---|---|---|---|---|---|---|---|
| plain cold, warm-up off | 31,312 | 150,306 | 63,072 | 204 | off | 3,364 (draw) | 205 | 20 | +467 | 254 / 735 |
| baked cold, warm-up off | 41,791 | 151,652 | 57,005 | 200 | off | **89,815 (kit.load)** | 152 | 17 | +500 | 89,458 / 96,757 |
| plain warm, warm-up off | 31,241 | 63,285 | 7,822 | 215 | off | 1,834 (before.other) | 108 | 8 | +507 | 208 / 444 |
| baked warm, warm-up off | 30,619 | 52,948 | 7,314 | 215 | off | 709 (side_draw) | 73 | 0 | +496 | 11 / 44 |
| plain cold, warm-up on | 315,114 | not settled | 7,129 | 383 | 47/122 in 300.0 s (stopped); view held 82.9 s | **52,086 (kit.load)** | 134 | 12 | +512 | 51,759 / 52,151 |
| baked cold, warm-up on | 284,138 | not settled | 7,258 | 525 | 91/122 in 264.7 s; view held 82.7 s | **67,551 (kit.load)** | 153 | 14 | +440 | 67,385 / 68,504 |
| plain warm, warm-up on | 212,954 | 350,990 | 11,522 | 699 | 137/138 in 187.7 s; view held 43.7 s | **55,864 (kit.load)** | 128 | 16 | +430 | 55,699 / 69,280 |
| baked warm, warm-up on | 44,098 | 219,538 | 11,512 | 646 | 135/136 in 0 s; view held 0 s | 991 (side_draw) | 83 | 0 | +428 | 12 / 54 |

Load, Settled and Worst start frame come from the probe's START line (StartupMonitor's `settled` line in startup.jsonl).
Pipelines at start is the START line's pipelines (StartupMonitor). Walk pipelines is PLACE `pipelines=`. "Not settled"
means StartupMonitor gave no settled time before the walk began (settled_ms=0).

**Sizes.** The plain pck is 3,893,760,181 B and the baked pck is 3,898,424,946 B (+4.66 MB). The binary is 73.5 MB in
both. The probe preset ships everything, so these packs are not release-sized. The baked set is 62 files, 4,652,068 B,
all `res://.godot/shader_cache/<ShaderRD class>/<hash>/<hash>.vulkan.cache`. Of that, 30 are SceneForwardMobileShaderRD
(4.33 MB: the materials of scenes and resources) and 32 are the engine's own shaders (canvas, sky, copy, tonemap,
particles and others; 0.32 MB). This is only the Mobile set for Vulkan. A Forward+ set needs a second export
(`--baked=forward_plus`) and was not measured, and neither were DXIL or Metal sets.

**Findings.**

1. On this iGPU the baker does not remove the cold-start stalls. Cold with warm-up off: the worst start frame is 57.0 s
   baked against 63.1 s plain, settled at 151.7 s against 150.3 s, and the worst walk frame is 89.8 s (kit.load) baked
   against 3.4 s (draw) plain. Cold with warm-up on: 67.6 s against 52.1 s, both kit.load. Each run is one sample, and the
   kit.load stall moves from run to run (it hit plain cold-off as a draw stall instead). So these runs do not show baked
   is worse, but they do show it is not better.
2. The stall is the driver's pipeline compile (Mesa ANV turning SPIR-V into Intel code), not Godot's GLSL-to-SPIR-V
   compile, which is the part the baker removes. Warm caches (Mesa's disk cache plus Godot's pipeline cache) remove the
   stall: with warm-up off the worst kit.load is 208 ms plain and 11 ms baked.
3. The baker covers little of what the game draws. After the cold walk with warm-up off, user://shader_cache still held
   42 scene shaders compiled at run time in the baked build, against 52 in the plain one. So about 10 of 52 came baked.
   With warm-up on it was 77 against 78. The rest are made in code: MaterialLibrary's StandardMaterial3D feature
   combinations and the see-through and faded twins. The baker only sees materials saved in exported resources and
   scenes (verified from `editor/export/shader_baker_export_plugin.cpp`, 4.5-stable: `_customize_resource` and
   `_customize_scene`).
4. The warm-up is the one place the baked build is ahead. Cold, it warmed 91 of 122 kinds in 265 s, against 47 of 122 in
   300 s for plain, where the warm-up stops at 300 s. On the second start with warm-up on, baked spent 0 s warming and
   loaded in 44 s. Plain spent 188 s finishing the kinds its first start had left and loaded in 213 s, and its walk
   still met a 55.9 s kit.load stall. That stall came while the warm-up's background pass was still building pipelines:
   **a kit load waits behind the warm-up's pipeline builds**. This finding belongs to PERF.18 and PERF.50. The plain
   first start's unfinished warm-up and the baked one's twice-as-fast warm-up (the iGPU's heat, one sample) cannot be told
   apart here.
5. The baked export printed two `Error parsing key '-15616'` lines and several Unicode NUL parse errors that the plain
   export did not. They were not looked into, and the baked build ran the walk all the same.

**The user's questions (2026-12-04: per-platform shader packs `shaders-linux`, `shaders-windows`, `shaders-macos`
beside each platform's engine, with the shared asset packs byte-identical).**

- *Which host bakes which API.* The Godot 4.7 export docs, verified: an editor on Linux bakes Vulkan (SPIR-V) only, one
  on Windows bakes Vulkan and Direct3D 12 (DXIL), and one on macOS bakes Vulkan and Metal. So DXIL needs a Windows host
  and Metal a Mac. Not verified: the code-level conditions (the platform plugins and the D3D12/Metal shader containers
  were not read); which driver 4.7 uses on Windows by default (project.godot sets no
  `rendering/rendering_device/driver.windows`, so a Linux host can bake for Windows only if that is Vulkan); and whether
  a Vulkan set baked on Linux has the same bytes as one baked on Windows.
- *Size of each set.* Linux, Vulkan, Mobile: 4.65 MB (measured). Forward+, DXIL and Metal: not measured. The baker bakes
  only the renderer the exporting editor runs, so shipping both Forward+ and Mobile means two baked sets per platform
  (from the code: the live renderer is hashed into the cache key; not tried).
- *Its own pack.* Godot's export has no such option. The only one is `shader_baker/enabled`, and the plugin adds the
  baked files to the one export with `add_file` (4.5-stable source, verified). They land under `res://.godot/shader_cache/`.
  `tools/release/packer.py` (`assign()`) gives every `.godot/` file that no source made to the `code` pack, and
  `tools/release/merge.py` refuses a pack whose bytes differ between the platforms' builds. So a baked release would
  fail at merge today. The user's layout is a packer rule: `.godot/shader_cache/**` goes to a per-platform entry
  `shaders-<platform>`, named like `engine-<platform>`, and `code` stays the same on every system. Not verified: whether
  the renderer finds baked shaders in a pack mounted after start (PackLoader). They are looked up when a shader is first
  compiled, so the pack must be mounted before the first material is drawn, or it must be the main pack.
- *Windows check.* Not run. The templates are installed (`windows_release_x86_64.exe`), but a baked Windows export from
  this Linux host can carry only Vulkan code (above), so it would not answer the DXIL question.

**Recommendation.** Do not turn the baker on for releases now. On the laptop's iGPU it removed none of the cold
stalls, because they are driver pipeline builds. It covers about a fifth of the scene shaders a walk compiles. And a
release would need a GPU-backed export per host (a Windows host for DXIL, a Mac for Metal) plus a packer change. Do not
write MaterialLibrary's code-made kinds out as resources only for the baker either: that raises coverage but not the
stall, which is pipelines. The stalls go away on the pipeline side: the kits' materials in the warm-up (PERF.18), the
warm-up never blocking a kit load, kit.load off the main thread's wait (PERF.50), and the pipeline cache. Still open
before the ticket closes: the same runs on arch (Forward+, NVIDIA, the study's own machine), where Godot's own compile
may be a bigger share. If arch shows a real gain, the packer rule above is the way to ship it.

### 2026-12-06: the release bakes Forward+ (branch perf/39-baked-release), measured on the test machine

Built: the release presets export with `shader_baker/enabled` (ADR 0269). tools/release/build.sh exports from a Vulkan
Forward+ editor under Xvfb, with `.godot/exported` cleared first (its customization cache hid unchanged resources from
the baker and kept old shaders) and project.godot put back afterwards (an editor with a display rewrites it). Every
material kind MaterialLibrary can make is a saved resource (data/render/material_kinds/, 359 kinds, made by
tools/material_kinds.sh from MaterialLibrary.kinds(), checked by tests/material_kinds_smoke.gd, facts row
render.material_kinds). MaterialLibrary makes its materials from them, and the warm-up takes them too
(ShaderWarmup.plain_from). The packer zeroes the padding Godot copies uninitialized into each baked file. After that the
Linux and Windows baked sets are byte-identical (677 files, 154.5 MB, 80 MB at zstd -19), so they ship in the code pack
and merge.py's check stands. The baked files have to be in the main pack: the renderer looks for
res://.godot/shader_cache only when it starts.

Windows: 4.7.2 defaults `driver.windows` to vulkan. The Vulkan container ignores the platform, so a Linux host's bake
serves Windows. macOS (FEAT.426) would need a Metal bake on a Mac editor, shipped as a `shaders-macos` pack beside its
engine. That works because the code pack already holds the folder.

LandBake: its variants are `Shader.new()` in code, so they are not baked. To be baked they must become saved
.gdshader files plus saved ShaderMaterials. That change belongs to the bake reshaping session and was not made here.

Coverage on the walk 1578 -> Bree: plain compiled 88 scene shaders at run time, baked 54. The 54 still compiled are
made in code (LandBake, TuftShader, InstanceSurround), ShaderMaterials made in code from project .gdshader files, and
twins of kit materials.

Walks, Forward+ on the RTX 3060 Ti off screen, warm-up on, long_frames_probe `--start=local:1578 --places=bree`. One
run each, beside a landing package's bake (load average about 7). Compare the rows with each other only:

| Run | Load ms | Settled ms | Worst start frame ms | Warm-up kinds, set s | Walk worst ms (owner) | kit.load worst / sum ms |
|---|---|---|---|---|---|---|
| plain warm | 18,743 | 51,332 | 1,988 | 136/137, 0.0 | 958 (kit.load 495) | 495 / 1,224 |
| baked warm | 20,797 | 55,084 | 2,006 | 136/137, 0.0 | 175 (draw 73) | 18 / 61 |

Cold pair, 2026-12-06 03:24-03:32, in a quiet window (no gate or package beside it), plain then baked back to back,
empty XDG_DATA_HOME and XDG_CACHE_HOME. Under Xvfb about 37 ms of each frame is the NVIDIA driver's copy-back (Blue
Mountains' measurement, <storage>/advice-2026-12-06/perf-models-measure.md), so medians are not scene cost; the stalls
of seconds compare fairly:

| Run | Load ms | Settled ms | Worst start frame ms | Warm-up kinds, set s, view held s | Walk worst ms (owner) | kit.load worst / sum ms | shader_cache files after |
|---|---|---|---|---|---|---|---|
| plain cold | 79,940 | 131,771 | 1,834 | 123/124, 72.2, 15.4 | 1,233 (draw 904, cave_shell 310) | 183 / 770 | 152 |
| baked cold | 71,473 | 129,129 | 1,810 | 123/124, 64.5, 19.5 | 1,294 (draw 911, cave_shell 365) | 272 / 495 | 56 |

Reading: on this discrete GPU the baker shortens a first start a little (load 8.5 s less, the warm-up's set 7.7 s
less) and leaves the cold walk's worst frame where it was (drawing and the cave shell, not compiles). The clear gain is
on every later start: kit loads drop from 1.2 s to 0.06 s summed and the walk's worst frame from 958 to 175 ms. The
first-start gaps left are PERF.18's (the held set and the code-made shaders). Raw logs <storage>/perf39-arch/runs/.

### Note from PERF.18 (2026-12-06, Fable's design review section 3)

PERF.18 generates the warm-up's held set (`data/render/warm_kinds.json`, `tools/warm_kinds.sh`, ADR 0271): the kinds
the game draws, each a material id on a vertex format. Once it is in, the export could bake only the saved kinds that
set names instead of all of `MaterialLibrary.kinds()` (154 MB, most flag combinations never drawn): one list, two
readers. Not done in PERF.18's branch; a follow-up for this ticket.

## Handoff / resume

Updated: 2026-12-06 CET
Implemented: the items above, on branch perf/39-baked-release (WIP commits)
Validation: material_kinds_smoke and material_library_smoke passed; python test_release_packer and test_release_packs passed; warm and cold pairs measured
Next action: tools/quick_gate.sh (GATE_JOBS=1) and tools/handover_check.sh; no PLEASE LAND without the user's word (2026-12-06: "Do not land perf tickets yet")
Blockers / unverified: the full gate; the size cost (+80 MB download) waits on the user's yes
