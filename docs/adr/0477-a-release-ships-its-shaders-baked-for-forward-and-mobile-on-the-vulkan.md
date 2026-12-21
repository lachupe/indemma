# 0477 — A release ships its shaders baked for Forward+ and Mobile, on the Vulkan driver
Status: accepted
Date: 2026-12-21   Decided by: the user (source decisions 2026-12-06 and 2026-12-17)
Tags: release, render, start-up, tooling   Tickets: PERF.39, PERF.135

Note: Accepted (merges two accepted decisions; no new rule).

## Evidence
- 2026-12-17, told only Forward+ is baked: "What? Why? Put it for sure" (0413)

## Decision
1. `build.sh` exports twice with `shader_baker/enabled=true` from a Vulkan editor off screen, Forward+ (the shipped pack) and
    Mobile, with `.godot/exported` removed first. The build host needs a Vulkan device (a software one
    would do). (from 0269, 0413)
2. `packer.py` joins the Mobile export's `.godot/shader_cache/` into the code pack. A path baked by both must hold the same bytes,
    else the build stops. The build fails unless the pack holds both SceneForwardClusteredShaderRD and
    SceneForwardMobileShaderRD caches. Compatibility is not baked. (from 0413)
3. `project.godot` pins `rendering/rendering_device/driver.windows="vulkan"`. An editor that saves the file drops the pin;
    `build.sh` puts it back. (from 0269)
4. Every material kind `MaterialLibrary` can hand out is a saved resource in `data/render/material_kinds/`, written by
    `tools/material_kinds.sh` from `MaterialLibrary.kinds()` and checked by `material_kinds_smoke`: the baker sees only saved resources. The
    warm-up takes the same ones. (from 0269)
5. The baked set ships in the code pack, the one main pack: the runtime reads only what is mounted when the renderer starts. It is the
   same bytes for Linux and Windows (the packer zeroes the padding). A platform whose set differs gets a `shaders-<platform>` pack beside
   its engine. (from 0269)

## Why
Baking removes Godot's own shader compile, a part of the warm-up that took 130 s on a Windows start. The weakest machines start on Mobile.

## Consequences
- The driver's own pipeline compile stays on the player's machine: ADR 0478. The packs and the build: ADR 0474.
- Direct3D 12 on Windows would need a Windows build host and a pack of its own. (from 0269)
- Open: Metal needs an export on a Mac; `LandBake`'s variants are baked only once they are saved resources.

## Replaces
- 0269: carried in 1, 3-5. Dropped: "Only Forward+ is baked" (0413); merge.py's same-pack check (merge.py was deleted by 0284).
- 0413: carried in 1, 2.

## Sources
ADRs 0269, 0413, 0284; `tools/release/build.sh`, `packer.py`; `tools/material_kinds.sh`; docs/manual/releasing.md.
