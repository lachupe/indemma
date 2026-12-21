# 0292 — The lowest hardware the release stands behind is the Intel MacBook Pro with a Radeon Pro 5300M
Status: superseded by 0465
Date: 2026-12-08   Decided by: the user
Tags: release, render, perf, start-up   Tickets: FIX.996, FEAT.556, PERF.15

## The user's words
> "Collect information of this and may be other relatively old cards limitations. We need to set the lowest bar, i think this radeon is fine to be it"

## Context
A tester's MacBook Pro (Intel, Radeon Pro 5300M with 4 GB beside an Intel integrated GPU, 16 GB RAM, macOS 14.7.1)
could not start the release 0.1.0 on any renderer (FIX.996) and started later the same day on lowered settings, at
about 10 frames a second. The game had no stated lowest machine; ADR 0031 names the ThinkPad laptop as the performance
target and Compatibility as a fallback that is not a target.

## Decision
1. The lowest machine the release stands behind is that Mac: its limits, as its drivers report them, are the bar every
   shader, texture and start-up step must stay inside. The numbers that bind, as its drivers report them: OpenGL 4.1
   16 textures a fragment shader (80 combined), 4096 fragment uniform components; Vulkan through MoltenVK 128 sampled
   images and 16 samplers a stage, 64 KiB uniform buffers; 16384 texels a side, 2048 array layers; BC compression,
   no ETC2 or ASTC; about 4 GB of graphics memory (sources: vulkan.gpuinfo.org report 35836, opengl.gpuinfo.org
   report 8164, Apple's OpenGL and Metal capability tables). The macOS GPU watchdog ends any one piece of GPU work
   that runs too long; the release's first crash there was that.
2. "Stands behind" means: the game starts there with no flags and no hand-edited file, takes input, and is playable on
   the lowest preset (FEAT.556). Full looks are not promised there.
3. Hardware below the bar in any line (less graphics memory, less RAM, an older driver) is not promised; the game still
   tries its safest settings there and says so.

## Why
Not recorded beyond the words above.

## Consequences
The bar is about limits and driver strictness; the speed target stays ADR 0031's ThinkPad. Rules that follow and are
decided one by one: a ceiling of texture inputs a shader (ADR 0293); not yet decided: a budget for one
piece of GPU work, a memory budget. Whether Compatibility must work on the bar machine is open: its OpenGL driver
allows 16 textures a shader and the land needs more today.

## Sources
FIX.996; the hardening draft (branch docs/hardening-old-gpus, not landed); the user's message of 2026-12-08.
