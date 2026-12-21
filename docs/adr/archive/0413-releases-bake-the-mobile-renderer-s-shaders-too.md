# 0413 — Releases bake the Mobile renderer's shaders too
Status: superseded by 0477
Date: 2026-12-17   Decided by: the user
Tags: release, render, perf, start-up   Tickets: PERF.135, PERF.39, PERF.132

## Evidence
The user, 2026-12-17, told that only Forward+ is baked while the adapter rule puts the weak machines on Mobile:
"What? Why? Put it for sure".

## Context
ADR 0269 bakes the Forward+ shaders in the release (one export from a Vulkan Forward+ editor). Godot 4.7.2's baker
bakes only the renderer the exporting editor runs, so Mobile was never baked. The adapter rule
(data/render/adapter_rules.json) puts the fragile and careful tiers on Mobile: the Mac, integrated chips, older cards,
little memory, drawing by the processor.

## Decision
- tools/release/build.sh exports the game twice from a Vulkan editor off screen: Forward+ (the shipped pack) and Mobile.
- tools/release/packer.py joins the Mobile export's baked shader caches (`.godot/shader_cache/`) into the code pack
  (`with_baked`); a path baked by both exports must hold the same bytes, else the build stops.
- The build fails unless the code pack holds both SceneForwardClusteredShaderRD and SceneForwardMobileShaderRD caches.

## Why
The weakest machines start on Mobile, where a first start compiles every shader from source; baking removes that part.

## Consequences
Revises ADR 0269's consequence "Only Forward+ is baked": Forward+ and Mobile are baked, Compatibility still is not (the
baker does not serve it). A release export takes a second export's minutes and scratch space. Metal (macOS) still needs
an export on a Mac (a GitHub macOS runner, not yet tried); the driver's own pipeline compile stays on the player's
machine (the warm-up and its cache).

## Sources
PERF.135; PERF.39 (the baker bakes the exporting editor's renderer); tools/release/build.sh; tools/release/packer.py.
