---
id: "PERF.3"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: ["FEAT.331"]
owner: "unassigned"
closed: "2026-12-18"
---

# PERF.3 — asynchronous model loading with cheap stand-ins: never wait for a file in a frame
Depends on: PERF.1 (the load test tour)
## Goal and scope

The user's basic idea (2026-11-21): models load asynchronously, off the main thread; until a room's real model is
loaded, a cheap model stands in for it, and figures without their body yet get a dummy one. A frame never waits for a
file.

- A stand-in kit loaded at warm-up and kept: a cheap tree, bush, rock, wall, house, a dummy figure per main race and mob
  shape (taken in from PERF.12).
- KitLoad.scene() today waits for a file still being read (load_threaded_get) or reads it there and then; on 2026-11-20
  one frame waited 5.2 s (hrtimer_nanosleep) for a background read. Instead: the piece is placed with its stand-in, the
  file is asked for, and the real mesh replaces the stand-in once it is in (no visible pop where it can be helped:
  swap out of view or with a short fade).
- The long-frame log names the file of a slow read (today it names only the phase).

## Acceptance

- No frame in the tour has kit.load over 16 ms.
- Every model kind and figure has a stand-in; the stand-in kit's memory and the start's time are in the results table.
- A stand-in is replaced within a second or two of its file arriving; nothing stays a stand-in.

## Validation

the load test tour (PERF yardstick, PERF.1) before and after, on the ThinkPad and on arch; the numbers in this ticket; quick gate.

## Decisions and evidence

Assigned 2026-12-06 to Coordinator, with a Fable advisory review before implementation and after. The user, 2026-12-06 (verbatim): "I want the following tickets to be tackled: perf 14, perf 11, perf 3, perf 10, perf 2, and in the end perf 50 / release train should take: perf 18 perf 24 / bake reshaping takes: perf 15, perf 38 and perf 37 / Do a fable advisory review before implementation and after"


Frame 13648 of the cold run 2026-11-20: kit.load 5258 ms, of it 5171 ms hrtimer_nanosleep. Design call (how a stand-in swaps without a pop) for a Fable adviser if it stops the ticket.
Filed from the performance draft of 2026-11-21 (the user's list, in the user's order, and the additions); to refine, with a
Fable adviser where a design call stops it.

## Handoff / resume

Updated: 2026-11-21
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: refine, then measure with the tour
Blockers / unverified: the tour (PERF.1)

### 2026-12-04: slice of PERF.50 (blocked frame time under 15 ms)

Part of PERF.50 (one frame budget, a long-frame breaker, a ratchet); the C++ client engine is on hold, so this is the route. Priority raised to P1. 
The user, 2026-12-04 ~19:50: "About the C++ engine, lets no push this right now. Points: * transcript stays an issue * keybinds are ugly * networking is in c++ already, client directly should not have any issues, i guess? * engine in C++ will requre a rewrite in case we manage to go web, right? webassembly wont work, right? So, we got to focus on frame time, async processing and similar things. Frame time may be high, but blocked frame time must be below 15ms or so. If we will not manage to get that - then we need C++ engine etc. Write everything down in tickets (update PERF tickets), align with laptop and second agent on arch. Push for stabilization, but we shall place this topic higher on priority list." Earlier: "Player keypresses MUST be processed instantly."

### Slice 1 (2026-12-04, branch perf/no-file-waits-2; PERF.50 slice (d) 2)

Done: KitWarmer.ready_for() lost both time-outs (WAIT_MSEC 1.5 s, WAIT_READING_MSEC 6 s): a room ahead (the window's and
ReachPreload's rooms built out of sight) is built only once its props' files are in, its files go to the front of the reads,
a missing file holds no room, one held past 10 s is said once (no cap). The old time-outs were where a room was built on a
file in flight and KitLoad.scene() then sat in load_threaded_get() (the 1-5 s kit.load frames). KitLoad moved to
src/runtime/render; every model file the world reads goes through KitLoad.scene() (PERF.11). Rule test: kit_load_smoke's
warmer_holds() (a room held for a file not in, past the old time-outs, ready once it is in; a missing file holds none);
architecture_smoke's model_read kind forbids a model read past KitLoad (ratchet to 0).
Not done (the acceptance is not met): the body's own room is still built at once, so entering an area nobody read waits for
its files in the frame (MapWindow.warm_first_pending(): `id == current`), and a room's "likely" files (wall kits, ways,
feature pieces) are not waited for. Step 2 (build without the file, the room rebuilt when it is in) is a visible change held
by the Coordinator; the study found a null piece would be cached for good as a fallback in TerrainDressing.mesh_for(),
WallPieces (MaterialLibrary.shapes().built()), RoomWaysBuilder and NatureKit.clump(), so it needs one cache guard
(KitLoad.misses()) and a forbid check first: <storage>/houses-sides-1202/perf3/PLAN.md. Measurement: no tour run (arch's
slots held by the landing package); before/after numbers still owed.

### Slice S0 (2026-12-06, branch perf/3-standins-s0): the stand-in set and its two owners

Design: Fable, <storage>/perf/fable-standins-1206/DESIGN.md (sections 1 and 4, row S0). PERF.12 (the always-loaded stand-in
kit) is folded into PERF.3: its kit is this slice.
Done: one shader and material for every stand-in (src/runtime/world/shaders/stand_in.gdshader, StandInMesh.material(): vertex
colour times the instance's `tint`, matte, flat). World pieces: StandIns gains 13 kinds (broadleaf, conifer, bush,
tuft, house, tower, tent, ship, deck, post, panel, item, block) and StandIns.SHAPES, the 20 loading shapes (fence, door_leaf
and arch are the existing fence_post_rail, door_leaf_planks and arch_built); shape_mesh(). Figures: Silhouettes
(src/runtime/bodies/silhouettes.gd), 24 shapes made in code (the design's table lists 24: man, elf, dwarf, hobbit, orc,
troll, mount with its `saddle` point, quadruped, hound, bird, and the 14 old ones), model path `silhouette:<shape>`,
BodyModel.load_scene()/exists() resolve it, EntityView paints the archetype's tint. The 14 silhouette .tscn and
tools/make_silhouettes.gd are deleted (the .tscn retired from the release set, data/release/creatures.txt; they stay in the store's library). The shared mesh helpers and the one material moved to StandInMesh (src/runtime/render), below both owners.
Facts rows figure.silhouette (every archetype and the townsfolk name one, 42 added; CreatureCatalogue.silhouette_of()) and
model.stand_in (tools/model_stand_ins.gd writes data/render/model_stand_ins.json: 1,454 model files, path to shape, box
min, box size, file hash; creatures, animations and texture variants are outside it: a figure's stand-in is its silhouette).
The catalogue's `stand_in` keeps its meaning (a substitute real body).
Rules: tests/stand_ins_smoke.gd _loading_shapes(), tests/creatures_smoke.gd (every archetype names a silhouette),
tests/test_model_stand_ins.py (every model file has a row written from its current bytes).
Behaviour now: a beast with no installed model and no silhouette before (wolf, spider, bear...) is drawn as its silhouette
instead of nothing. Nothing else uses the set yet (S1-S3).
Next action: the user's look at <storage>/perf/standins-s0/sheet.png (matte one colour, recommended; or half see-through),
then S1 (KitLoad never waits).

### Slice S1 (2026-12-06, branch perf/3-standins-s1 off perf/3-standins-s0): KitLoad never waits

Design: Fable, <storage>/perf/fable-standins-1206/DESIGN.md (section 2, row S1); notes <storage>/perf/standins-s1/NOTES.md.
Done: KitLoad has two modes, PLAY (a renderer; INDEMMA_KIT_WARM) and OFFLINE (headless tools and tests: a read at once).
In PLAY scene() never waits and never reads in the frame: the real scene where it is in memory, else the file is asked
for and the stand-in scene is handed (one mesh, the record's shape fitted to the real model's box, model.stand_in).
late(path, call) calls back with the real scene (null where the read failed), instance(path, parent, dress) places the
stand-in node and swaps the real one into its place, into(target, property, path) sets a placeholder texture first.
poll() runs once a frame by itself and delivers under FrameBudget's `kit.swap` (2 ms, at least one file). The wait, the
cold read, the counters waited/cold and the slow-read list are gone by construction. One memo, ModelMeshes: a mesh made
of a stand-in is kept only until its file comes, then made again (pairs old -> new for the rooms' swap); NatureKit,
TownKit, CaveKit, WallPieces and the containers' meshes moved onto it; owner caches (SideDraw, SideKitDraw, CoverClutter,
MapFiller, RoomWaysBuilder) keep a stand-in-made mesh only until its file comes (ModelMeshes.keep()); ShapeLibrary.built()
refuses one. BarrierPreload reads through late(); KitWarmer is a read-ahead order only; KitMisses, the hold of rooms ahead
(warm_first_pending, hold_for_kits, ReachPreload's wait) and the likely sets are deleted (S4's deletes, done here).
Rules: architecture_smoke kind `blocking_load` (load(, ResourceLoader.load(, load_threaded_get(, OS.delay_, force_sync(,
KitLoad.settle(, KitLoad.mode = in src/; KitLoad's and the kits' 0, the rest named per file: S3 bodies, S5 textures,
own threads and the exit path); kit_load_smoke never_waits() and late_equals_early() with a reader that never finishes.
Not landable alone: rooms keep the stand-in meshes they were built with until S2 swaps them in place.

### 2026-12-07: S1 + S2 handed over (arch worker)

Branch perf/3-standins-s1 (holds S0): main merged in; S2 compiled and tested. Main's new sounds (command_voices, loop_voices,
point_sounds) and the guide's pictures now take their files through KitLoad.late() (they read them with take()/load() on the
main thread); late() reads any resource when nothing is threaded. kit_load_smoke compares the late rooms by id (a room built
again stands last in the window). Gate passed; named tests passed (sounds, guide, filler, side draw, local spaces, containers,
ships, weapons, bridges, smials, portals, town sides, map). Red shared with main: local_spaces_smoke (117063 tree pick).
Not done: S3 (figures), S5 (textures), the before/after tour.


### 2026-12-08: handed back (arch worker winds down)

S0, S1 and S2 are on main (nb1207k, 8390545124). Open and unowned: S3 (figures' bodies read through KitLoad.late()), S5 (textures
through into() with a placeholder), and a before/after tour on the laptop preset. The `blocking_load` allowance in
tests/architecture_allowlist.json names the files S3 and S5 must bring to 0. Next owner: whoever the coordinator gives it.
