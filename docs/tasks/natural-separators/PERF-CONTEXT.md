# Performance context for the separator work (the laptop check, 2026-10-23)

From the ThinkPad session's résumé (work branch `perf/land-shader`, pushed, not landed). Binding for every package
of this study: the laptop (ThinkPad T14, Intel Arrow Lake iGPU, Mobile renderer, Vulkan, 1920x1080, 30 fps cap,
Kit 2k trees, tree shadows All) is the performance target.

## What was slow
1. **The GPU, not the scripts.** Long frames ~1 s, almost all `draw` waiting on the GPU; script work ~50 ms.
2. The iGPU clock swings 850-1450 MHz (power limit, heat): the same view 147 -> 314 ms in one run. Measure A/B in
   pairs under one clock (`frame_cost_probe --alt-land ... --alt-repeat=N`).
3. At room 7014 (A Natural Bridge, Misty Mountains) the land is ~130 of 147 ms GPU; per-pixel bound, plus ~35 ms that
   does not scale with pixels (ring 0: 1.18 M triangles in one mesh, never culled):
   - ground picture surface (CC0 grass etc.): ~41 ms (hex tiling, 3 taps a layer, +3 bump, +3 broad, 4-5 layers a
     pixel, ~30-45 reads);
   - mountain picture surface: ~15 ms (12 reads on every land pixel; pictures imported lossless);
   - the rest of the land shader: ~65 ms (~80 noise taps, ~25 height reads, the rooms loop).
4. NOT the cost at 7014 (each hidden, no gain beyond noise): sun and tree shadows, trees, props, land features
   (dressing), the rooms' built geometry and grounds, scatter, figures, water, horizon. Towns not measured.

## CPU side (walk through Bree and Fornost, `long_frames_probe`)
Hitches of 250-500 ms come from building rooms while walking: over one walk room.build 13.5 s, **room.sides 9.1 s
(walls, borders, barriers)**, kit.mesh 3.7 s, room.dressing 2.9 s, of 159 s of slow frames (GPU draw waits 71.5 s).
kit.load waits on the disk. **For barriers: room.sides and room.dressing are the owners to watch, and kit loads on
the main thread.**

## Done on perf/land-shader
- Shader fixes (no visible change): the old flat rock path skipped under the mountain surface; the mountain surface
  gated off gentle non-mountain ground; snow skipped far under the snow line; ground pictures faded out under full
  rock; two-way (biplanar) rock; rock bumps only near. 7014: ~140 -> ~87 ms.
- Land bake prototype: colour/normal/cover baked into 3 levels round the camera; ring 0 drawn from them with cut faces,
  cover and light live. Ring 0 ~87 -> ~40-50 ms. Not wired into the game yet.

## Rules for new shader work
- Uniform `bool` switches keep all code compiled (register pressure on Intel): prefer compile-time variants (#define).
- Texture reads after a per-pixel branch need derivatives from before it (`textureGrad`).
- Gate expensive paths by where they can show (with a margin covering the noise); never compute what the next block
  overwrites.
- No vector indexed by a variable (SPIR-V OpVectorExtractDynamic); arrays are fine.
- Measure on the laptop briefly, in A/B pairs; iterate and capture on the desktop (arch).

## What this means for the separators

The user, 2026-10-23: "we might have to think about reworking the shaders, but we do need mechanics how to do
barriers and land." So the study designs the MECHANICS first (how barriers and land are made: bake, geometry,
placement, materials); performance is a cost column per package with its optimizations, not a veto. A shader rework
is allowed where a mechanic needs it.

- A new look for cliffs/banks belongs in the land bake's baked colour (perf/land-shader) where possible, not as more
  per-pixel reads in the live land shader.
- Barrier building must not add to room.sides on the main thread; prefer fewer, larger pieces (continuous strips,
  MultiMesh), building off the main thread, or moving shape into the bake.
- Track A (feat91/growth-barriers, in progress) must report room.sides time before/after.
