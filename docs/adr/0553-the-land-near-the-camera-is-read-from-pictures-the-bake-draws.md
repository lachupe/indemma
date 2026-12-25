# 0553 — The land near the camera is read from pictures the bake draws
Status: accepted
Date: 2026-12-25   Decided by: the user via the coordinator
Tags: land, shaders, bake, perf, graphics   Tickets: PERF.216

## Evidence
The user, 2026-12-24: "Same prio 0. This got to get sane."
The user, 2026-12-24, on graphics memory: "i think graphics memory in this case is ok".
The user, 2026-12-25, answered "Yes" to the look.

## Context
The live land painter was a shader of about 82,000 instructions, and the game painted near land into textures at run time.

## Decision
- The bake draws the near land into place pictures (`data/world/land_place.bin`); the far levels show the land beyond.
- The game's land shader reads those pictures, plus two material arrays (`assets/floors/land_look.dds`,
  `assets/floors/land_slope.dds`) and `data/render/land_tiles.json`. It paints no land at run time.
- A land shader stays under 6,000 instructions. This is a hard gate.
- Compatibility reads the same pictures without the slope array, so it has near land.
- `data/world/land_place.bin` stays under 95,000,000 bytes.

## Why
To bring the land shader from about 82,000 instructions to under 6,000. The graphics memory the pictures take is accepted.

## Consequences
The two arrays travel in the store's floors pack; the place pictures travel with the world pack and every release.
A change to how the land looks is made in the bake's painter or the material arrays, and needs them built again.

## Sources
PERF.216, `docs/current/performance.md`, the coordinator's notes, 2026-12-25.
