# 0269 — Releases bake the Forward+ shaders on Vulkan; Windows is pinned to Vulkan
Status: accepted, revised in part by 0413
Date: 2026-12-06   Decided by: the user via the coordinator (Release train session)
Tags: release, render, perf, start-up   Tickets: PERF.39, FEAT.425, FEAT.426

## The user's words
> "Finalize and prepare this for release"

2026-12-06, after hearing that shader baking was not in the release and had been tried once, on the laptop. Earlier,
2026-12-04, with PERF.39's trial:
> "We probably need system specific shader packages then"

## Context
Godot 4.7.2's shader baker (export option `shader_baker/enabled`) compiles shaders to SPIR-V at export, so a player's
machine skips Godot's GLSL-to-SPIR-V compile. Read in 4.7.2's source (PERF.39's notes): it bakes only materials saved in
exported resources and scenes, only for the renderer the exporting editor runs (never under `--headless`), and only in
the container format of `rendering/rendering_device/driver` for the export's platform: Vulkan on a Linux editor,
Direct3D 12 only on a Windows editor, Metal only on a macOS one. 4.7.2's default `driver.windows` is "vulkan" (the
user's v0.0.1 log: Vulkan 1.4, Forward+). The runtime takes baked files from `res://.godot/shader_cache` only if that
folder is in the packs mounted when the renderer starts, which is the main pack alone. Most of the game's materials
were made in code by MaterialLibrary, which the baker never sees.

## Decision
1. The release presets (Linux release, Windows release) export with `shader_baker/enabled=true`; tools/release/build.sh
   exports from a Vulkan Forward+ editor off screen (Xvfb) with `.godot/exported` removed first (its customization
   cache otherwise hides unchanged resources from the baker and keeps shaders of earlier exports).
2. project.godot pins `rendering/rendering_device/driver.windows="vulkan"`: the Linux build host's Vulkan bake serves
   Windows. Direct3D 12 on Windows would need a Windows build host and a pack of its own. The pin equals 4.7.2's
   default, so an editor that saves project.godot drops it (the GPU export does: build.sh puts the file back); what
   holds the rule is build.sh's check that the code pack carries baked Forward+ shaders, which fails when the export
   platform's driver is one the Linux editor cannot bake.
3. Every material kind MaterialLibrary can hand out is a saved resource (data/render/material_kinds/, written by
   tools/material_kinds.sh from MaterialLibrary.kinds(), checked by tests/material_kinds_smoke.gd), and MaterialLibrary
   makes its materials from those; the warm-up takes the same ones.
4. The baked set ships in the code pack, the one main pack, the same bytes for Linux and Windows: the packer zeroes
   the padding Godot copies uninitialized into each baked file, and then the two platforms' sets are byte-identical
   (677 files, 2026-12-06), so merge.py's same-pack check stands. A platform whose baked set differs (macOS's Metal,
   FEAT.426) gets a `shaders-<platform>` pack beside its engine; it is found at run time because the code pack already
   holds the folder.

## Why
The user's v0.0.1 warm-up on Windows took 130 s; Godot's own compile is the part the baker removes. Measured on the test
machine (PERF.39, 2026-12-06 section).

## Consequences
- A release export needs a Vulkan device on the build host (the test machine's GPU; llvmpipe would also do).
- The code pack grows by the baked set (about 154 MB, 80 MB compressed at 2026-12-06).
- Only Forward+ is baked; a player on Mobile or Compatibility compiles as before. (Revised by 0413: Mobile is baked too.)
- LandBake's variants are made in code from world_terrain.gdshader and are not baked until they are saved resources
  (owned by the bake reshaping session; PERF.39 names what is needed).
- Supersedes nothing; refines FEAT.425's per-platform pack note: per-platform only where the bytes differ.

## Sources
PERF.39 (docs/tasks/backlog/perf/PERF.39.md), FEAT.425, Godot 4.7.2 source: editor/export/shader_baker_export_plugin.cpp,
main/main.cpp (driver defaults), servers/rendering/renderer_rd/renderer_compositor_rd.cpp,
servers/rendering/rendering_shader_container.cpp.
