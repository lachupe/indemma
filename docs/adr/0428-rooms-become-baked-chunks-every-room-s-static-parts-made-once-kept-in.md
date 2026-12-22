# 0428 — Rooms become baked chunks: every room's static parts made once, kept in RAM, a ring handed to the renderer; the live layer stays nodes
Status: accepted
Date: 2026-12-17   Decided by: the user ("Well, yes? Can we do it?", on rooms as chunks), design by the Performance session
Tags: bake, perf, streaming, rooms   Tickets: FEAT.664, FEAT.655, PERF.139, PERF.140, PERF.141

## Evidence
The user, 2026-12-17: "I'd say we build all rooms and keep them, fully ... We start in the room where the user logs in
and keep drawing. But preferably the user waits until we are fully ready", "keep them in memory, but swap in for
rendering in advance", "Implement it in the simpliest way, but without breaking any bake rules - per-edit should be
possible and cheap! change detection, no unnecessary fan out etc", "Laptop has 32Gb, throw in more preloads"; after a
laptop run: "Took some 10-20 seconds untol every detail loaded. Froze quite a bit"; on rooms as chunks: "Well, yes? Can
we do it?".

## Context
ADR 0415 made the side tiles baked chunks. The rooms are still built per room on the main thread by the ladder
(9-10 s of main thread in a 41 s forest leg; inventory and costs in FEAT.664). Building every room at start with
today's node builders would take 11-17 minutes of main thread and about two million nodes (Fable's design, FEAT.655's
links); the probe (poc/world-chunks-1217) showed chunk resources hold the world in 0.7-2.5 GB with equal pictures when
unique meshes are not merged.

## Decision
- A room's drawn parts are split into static parts and a live layer. Live: door leaves and way covers, way fills,
  lamps and mouth lights, exit labels and arrows, fade twins of faded walls, figures, particles, item state. Everything
  else is static.
- Static parts live in chunks keyed like the side tiles and room tiles: (frame, storey, x, y), a 64-unit square,
  the storey taken from the room.
- What needs no model is decided in the bake as rows per room, keyed by the room's stamp and packed per tile (8t's
  room tiles today; new families as Python steps over the piece store where the logic allows, ADR 0328), one exporter.
  A one-room edit re-computes that room and re-packs only its tiles.
- What needs a model is made at Loading: every tile read into RAM on workers, nearest the login room first; meshes and
  instance buffers made on workers or in small main-thread slices, kept for the session. Play waits for the arrival
  region (ADR 0404 item 6) and the Loading panel shows the fill.
- Only a ring round and ahead of the player is handed to the renderer, charged by bytes and time a frame, as
  SideDraw's ring; nothing is built when a chunk enters the ring.
- Knowledge never rebuilds on the main thread: a piece that depends on an ask is masked, or its room's rows are
  produced again on a worker and swapped in.
- Each family that moves deletes its node builder in the same change; no second path. Unique meshes are never merged
  (shaders read `MODEL_MATRIX`); repeated meshes are instanced.
- Order (FEAT.664's slices): RAM level and floors, dressing, shells, props (PERF.139), the ring and the live-layer-only
  room view (PERF.141).

## Amendment, 2026-12-22 (PERF.188, by the Performance fixer after an independent design review; the user has not decided it)
- The scattered dressing is handed to the renderer per room, not per tile, as a first step: the same batches keep the
  same culling, model levels, distance ranges and dial counts, and an undiscovered room needs no mask.
- Its ring is the window and the rooms the reach preload builds ahead. The buffers are made in the room's build and
  charged to its budget (`dress.lay`), not by bytes.
- While the room is still a view, a change of knowledge rebuilds that room on the main thread, as before. The rule above
  holds for a family only once no room build is needed for it.
- A drawn walk (upload, standing frame, draws) decides whether these parts are merged per tile.

## Why
The user's design and their words above; the probe's numbers show it fits; the bake pays once, the player never.

## Consequences
Extends ADR 0415 from side tiles to rooms. Revises ADR 0404 items 1, 2 and 5 for the moved families: the constructed-
rooms cache and its disk level (PERF.129) hold nothing once a family is chunked; item 6 stays. ADR 0313's ladder stays for
the live layer only. Cover, grass, the map filler, ring-0 land and water stay streamed.

## Sources
FEAT.664, FEAT.655, ADR 0415, ADR 0404, ADR 0328, ADR 0239; `<storage>/advice-2026-12-17/build-whole-world.md`;
`<storage>/world-chunks-1217/notes.md`; `<storage>/room-chunks-1217/notes.md`.
