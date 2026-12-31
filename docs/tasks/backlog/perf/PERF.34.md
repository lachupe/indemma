---
id: "PERF.34"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close all, then", "day": "2026-12-31", "source": "session Performance tickets, answer to the question whether these fourteen may be closed", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
---

# PERF.34 — PERF overview: the performance programme, findings, decisions and the ticket map
## Goal and scope

The game plays at ~7-8 fps on the ThinkPad (Intel Arc ARL iGPU, Mobile, 30.3 GB RAM) and ~20 fps on arch in Fangorn and
Mirkwood (2026-11-20/21). This is the topic page of the performance work: what was found, what the user decided, how
every change is judged, and the tickets by theme. Each ticket is one "move"; the load test tour (PERF.1) says which
moves matter and which do not.

## Rules of the programme (the user, 2026-11-21)

- Every PERF change comes with the load test tour (PERF.1) before and after, on the ThinkPad and on arch, its numbers
  in the ticket and in the tour's results table. "I want to know which moves improve performance and which do not."
- Things that never move belong to the bake; the overlay is the bake's input; one owner per thing (bake or game), nothing
  placed twice. Release-only bake steps (the merge) may stay off in development.
- Code-made geometry is replaced by pre-made models (LODs at import), not given LODs in code.
- Design calls go to a Fable adviser (recorded as decided by Fable); the floor's shader gets a full Fable review.
- No packed model file of our own: a release .pck does it; measure its effect only (PERF.19).

## Findings (2026-11-20/21)

- **Disk and swap, the laptop's biggest cause.** The game had 4.6 GB in RAM and 4.5 GB in swap (a 30 GB swap file, 17.6 GB
  used, swappiness 60); tasks stalled on the disk ~75 % of the time (/proc/pressure/io), memory pressure 2-4 %. Worst
  frame 10.1 s (draw 8.7 s, page-ins). The room buffer ceiling is 8 GB. /tmp is RAM: 3 GB of it was another session's
  files. A root process s1-agent (likely a security scanner) had 3.7 h of CPU; its share of the disk is not measured.
- **Main-thread waits on files.** kit.load frames of 1.1-5.3 s: one waited 5.17 s sleeping on a background read
  (KitLoad.scene() on a file still being read). The frame log names the phase, not the file.
- **Room work on the main thread.** Over the logged frames: room.dressing (cave interiors, TerrainDressing.build_cave_details)
  12.8 s, room.build 9.5 s, side_draw 4.1 s, room.sides 3.8 s, cover_clutter 3.6 s. The room plans run on workers; making
  nodes and meshes does not. The sides are the bake's (SideDraw draws data/world/side_pieces.bin); room.sides is the old
  per-room builder where the bake does not draw (doors, cave boundaries, indoors) - to confirm with the tour.
- **GPU-bound on the laptop.** draw the biggest phase; the main thread waited on the GPU fence ~100 of ~260 s; the GPU held
  by the package power limit (shared with the CPU), 400-2100 MHz. Hiding the floor's shader (terrain_land) took Bree from
  34 to 13 ms of GPU time: the single largest item.
- **Triangles in view.** Forest view 36.7 M in visible instances (0.7 M drawn after the engine's LODs): the new trees
  trees_1119 2,130 x ~11,000 = 23.6 M, Side_thicket 2,941 x 2,721 = 8.0 M. Bree 10.4 M: thicket 4.7 M, the town wall piece
  wall_Mesh_0 992 copies x ~1,860 = 1.8 M. Almost nothing has a draw distance (thicket, wall pieces, side trees: none).
- **Nodes.** MeshInstance3D.new() at 202 places in 95 files, MultiMesh at 24, rendering-server instances none; Bree: the
  wall piece in 749 separate nodes, 964 single mesh nodes. No occlusion culling at all.
- **Shaders.** The land shader's compile was fixed (FIX.572: 30 s instead of never); the land bake now waits for its
  variants with no cap and starts in play (FIX.573: compiled after 80 s on a cold laptop, no frame blocked). The start's
  warm-up makes 417-434 pipelines but 44-46 of 252 kinds "could not be made", and a walk still compiled 455 pipelines in play.
- **Textures and kits.** 3,096 textures VRAM compressed, 2,399 lossless (mostly icons and UI; ~220 drawn in 3D). Models
  load only when named, but KitWarmer.warm_kit() asks for all 178 nature kit pieces and the town pack's pieces at start.
- Notes: storage/perf/laptop-7fps-2026-11-20.md, storage/perf/laptop-7fps-2026-11-20/NOTES.md,
  storage/perf/laptop-2026-11-20-land-shader.md, storage/perf/laptop-2026-11-20-late.md (machine-local, not committed).

## The light versions: a low-poly picture of their own (the user, 2026-11-21)
The test of 2026-11-21 (Meshy meshy-t2.5 from the detailed pictures): the tussock at 1,127 faces is good; at 132
(tussock) and 325 (thicket) faces both came out crumpled, faceted lumps with the colour lost. So a light version is made
from a picture of its own, drawn low-poly, with our full version's picture given as the reference ("this is our full
version, we want this style of low-poly version of it"): docs/image-batches/2026-11-21-models-light.md, 29 light
models, one per family (one broadleaf for oak, beech, elm and ash...). Low-poly here only, by the user's word; the full
models keep the stylised hand-painted look. Supersedes "from the same picture" above.

## Two levels, full and light (the user, 2026-11-21: "sounds solid")
The three tree levels (Graphics > Trees: classic = Kenney 62-456 faces, 2k = Evolution's remeshed copies, high =
trees_1119 ~11k) become two: **full** (balanced and full presets) and **light** (the laptop preset, and PERF.3's
stand-ins). No middle level: Godot's import LODs already make the distance versions (forest view 2026-11-20: 36.7 M
faces in view, 0.7 M drawn), and a hand-made middle set costs a third round of pictures and jobs (the old 2k copies
were remeshes, against the model rules). The Trees row becomes light / full; "2k" and "classic" retire with the
Evolution and Kenney trees (FIX.578's "only new trees" with it).
| Kind | Full | Light |
|---|---|---|
| big living trees | 10k (cap 12k) | 600-900, one per family |
| dead trees, snag | 6k | 300-400 |
| young trees, small fir | 6k | 300-500 |
| thicket, bushes / barrier walls | 1.5k / 3k | 200-300 |
| small plants | 1-1.5k | 100-150 |
| rocks, stones, scree | 1.5k | ~80 |
| fences, gate leaves | 3k | ~150 |
Forest view (2,130 trees, 2,941 thicket pieces): full ~23 M + 4.4 M faces before the engine's LODs (as today); light
~1.7 M + 0.6 M. Texture memory weighs more than faces: every Meshy model has a 2048 px texture (~3-5 MB on the GPU
compressed); the light models import at 512 px (~0.3 MB), the full keep 2048 unless PERF.21 says otherwise.

Light test from the low-poly pictures (2026-11-21): the thicket at 206 faces and the broadleaf tree at 846 are clean,
readable low-poly models (the low-poly picture is what makes them work); the tussock at 101 came out as spiky shards
(the user: "does not look good"; "full may be ok"): grass-like pieces use their full model on both levels (the tussock
1,127 faces), with the engine's LODs. Leafy masses' full models need ~3,000 faces (the open thicket at 1,325 broke into
shards, at 2,601 it closed up).

Light set results (2026-11-21, 28 light models + retries): every light tree, the rocks (at 100 faces, Meshy's least), fences,
stump, log, flower patch, leaf crown, thorn hedge, palisade gate good; the field gate needs ~300 faces (at 132
its bars broke). Full model on both levels where the light one failed (the user: "light fern from above looks so-so"):
tussock, fern, weeds, mushrooms (the user: "light mushrooms are unrecognisable"; 82 faces), wattle gate (its woven panel falls apart at 256). Weak full models to redo: the bramble mound and the
blackthorn (new pictures); wheat dropped for a code-made grain clump (thin stalks do not survive a mesh).

## Tickets by theme

- Measure: PERF.1 (the tour, first).
- Memory and loading: PERF.2 (memory budget, no swap), PERF.3 (async loading with stand-ins, never wait), PERF.10
  (everything through the cache, read ahead), PERF.11 (the engine's threaded loader everywhere), PERF.13 (zone lists),
  PERF.25 (kit review), PERF.19 (measure a release .pck).
- Drawing less: PERF.4 (draw distances), PERF.5 (shadow distance), PERF.8 (impostors), PERF.22 (occlusion culling),
  PERF.23 (merged static geometry, HLOD, release bake step), PERF.24 (dynamic resolution).
- Cheaper things to draw: PERF.6 and PERF.7 (trees, thicket), PERF.15 (the floor's shader, a Fable review), PERF.21
  (compressed textures), PERF.33 (ground cover as precomputed textures).
- Less work per frame: PERF.20 (fewer nodes), PERF.16 (batching), PERF.14 (room building off the main thread, fixed
  things into the bake), PERF.18 (shader compiles in play). PERF.36 (baked room geometry as streamed tiles,
  from the cave shell).
- Code-made pieces to models (PERF.9, the umbrella), in the user's order: PERF.26 stone walls (first), PERF.27 rocks,
  PERF.28 roofs and ceilings, PERF.29 doors, ways and openings, PERF.30 towns and villages small, PERF.31 hobbit holes
  (improve), PERF.32 bridges.
- Folded in: PERF.12 into PERF.3, PERF.17 into PERF.9.
- HLOD, visibility ranges and mesh LOD (study 2026-11-27, docs/perf/hlod-lod-study.md): PERF.40 far shadows and the LOD
  threshold, PERF.41 one range rule following the zoom, PERF.42 levels on every drawn mesh, PERF.43 space stand-ins
  in the window's far ring (baked, part of PERF.23), PERF.44 impostors only if still needed (refines PERF.8).
- Install and wire the model set of 2026-11-21, retire the outdated models: PERF.35.

## Acceptance

- The tour's results table shows, per ticket, the move's effect on both machines; this page's findings are kept current.

## Validation

PERF.1 runs; each ticket's own numbers.

## Decisions and evidence

The user's notes of 2026-11-21 (this conversation): memory budget "singlehandedly improves stutter on laptop"; nodes and
static merged geometry "were about the first questions I asked about the engine"; leaves and cached shadows left out
(the trees are low-poly crowns; the sun moves).

## The models first (the user, 2026-11-21)
"I'd like to quickly do the models stuff while I have time." The model work goes first, because it needs the user's
pictures now and touches little code: the user makes the pictures (ChatGPT), then the models are made together (Meshy,
every paid step on the user's yes). Order:
1. Trees, all of them, alive and dead (PERF.6): the missing ones made; the Evolution of a Tree kit retired (its three
   dead trees are the last ones still drawn), so the set is one uniform look; the pictures and prompts of the current
   trees kept (pictures copied to keep/image-batches/2026-11-19-trees-inbox on arch, 2026-11-21; prompts in
   docs/image-batches/2026-11-19-trees.md; Meshy jobs in keep/meshy/trees-1119).
2. All the green stuff (PERF.7): thicket, bushes, branches, hedges, ferns, tufts, flowers, reeds, the greenery of the
   sides, reviewed and remade where needed.
3. The code-made walls, rocks and the like (PERF.26, PERF.27, then PERF.28-32 as before).
4. A light version of every one of them (below), for the laptop setting now and as PERF.3's stand-in later.
Then the list of 2026-11-21 one by one, refined and measured: PERF.2, PERF.5, PERF.4, PERF.10/11, PERF.18, PERF.15's
review. PERF.19 (.pck) and PERF.24 (dynamic resolution) move to the pre-release stage. PERF.20/16/14/23 wait until the
geometry work calms down. None of this may disturb the coordinator's solo warrior work on arch: no arch runs or
bakes while a package or bake check runs there; the model work lands as data and docs through the coordinator.

## The light versions (the user, 2026-11-21; to confirm)
Every new model gets a light version, for the low graphics setting now and as the stand-in of PERF.3 later. Trees that
look alike may share one light model (e.g. oak, beech and elm one broadleaf; pine and fir one conifer) where it is
worth it. The rules of the model process stand (decisions, "Model look"; model-process: never cut, decimate or remesh),
so a light version is made from the same picture as its own Meshy job at a low face count (smart topology,
target_polycount), not cut down from the full one; it keeps the painted look, never the faceted Kenney one. Once the
light set exists, the Kenney Nature Kit ("classic", the laptop preset's trees today) retires too.
Proposed face counts: trees full ~11k (as trees_1119), light ~1.5k; bushes and plants full 1.5-3k, light 300-600;
mass side pieces (rock 82k, stone 92k, block 90k, thicket 162k, tuft 42k, reed 40k records in side_pieces.bin) light
only, 100-400: at those counts a 3k model would cost far more than today's code shapes.

## Handoff / resume

Updated: 2026-11-21
Commit: tickets only
Implemented: nothing yet
Validation: none
Next action: PERF.1, the tour
Blockers / unverified: none

## Closing reason 2026-12-31

Overtaken: its rules were carried into docs/plan/performance-track.md.

## Closed by the user, 2026-12-31

> Close all, then

Source: session Performance tickets, answer to the question whether these fourteen may be closed. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
