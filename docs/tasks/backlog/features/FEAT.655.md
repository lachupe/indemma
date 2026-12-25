---
id: "FEAT.655"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "881bebc593 2026-12-18"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.655 — Whole world as baked chunks, side tiles first: posed in the bake per 64-unit tile with change detection, all in RAM, a ring handed to the renderer
## Goal and scope

Request (the user, 2026-12-17, in order): "I'd say we build all rooms and keep them, fully. I'd even say we do that live,
allowing the user to log in before it is finished. We keep filling the buffer on a side-thread. We start in the room where
the user logs in and keep drawing. But preferably the user waits until we are fully ready." / "Refine handling of the secret
exits and moving doors - this should be a door problem really?" / "And implement" / "Refine loading this ready tiles on
demand. I.e. keep them in memory, but swap in for rendering in advance" / "Actually the GPU can borrow up to 32Gb, so this is
not true about 3Gb. Lets ignore the video ram limit for now" / "Implement it in the simpliest way, but without breaking any
bake rules - per-edit should be possible and cheap! change detection, no unnecessary fan out etc".
Outcome: the world's static geometry is baked per 64-unit chunk (frame, storey, x, y), every chunk held in RAM, a ring round
and ahead of the player handed to the renderer. First family: the side tiles (SideDraw's runtime posing). Exclusions:
room tiles' runtime draw (ground, trees, props: already baked per tile by 8t), cave shells (PERF.97), far way fills (design
section 6, its own step).
Depends on: design `<storage>/advice-2026-12-17/build-whole-world.md` sections 6, 7 and the user correction; probe
poc/world-chunks-1217 @ ea7370e837 (`<storage>/world-chunks-1217/notes.md`, verdict GO).
Constraints: ADR 0328 (Python transformers, pieces in the store, binary exporters at the end), ADR 0239 (an edit builds only
what it reaches), ADR 0140 (workers do not bake), ADR 0266, the architecture split (bake never references src/runtime);
ADR 0415 (this ticket's design, accepted 2026-12-17 as the Performance session's call).

Fact and owner: new: side chunk rows (owner step 8c, bake/side_chunks/); the drawn side pieces stay SideDraw's.

## Acceptance

- A one-room edit on a scratch copy of the piece store re-computes only the side chunks whose stamps it moved (its own
  tile and, where its pieces cross, the neighbours'); an unchanged replay computes and writes nothing.
- Pictures at rooms 117089 (Bree) and 6321 (forest), off screen, same camera: they differ from main by no more than the
  run-to-run noise floor of the same build, measured in the same session (restated by the ticket owner 2026-12-17; was "under
  0.2 % of pixels over 8/255"). 2026-12-17 numbers, pixels over 8/255: the same build twice, main 0.20-1.85 % (Bree 1.70,
  forest 1.85), branch 0.07-0.63 %; main against branch (warm runs) spawn 0.19-0.20, Bree 0.08-0.22, forest 0.84-0.92, bank
  corner 117326 0.27-0.37, back 0.08-0.20 %.
- Handing a chunk to the renderer costs under 2 ms on the main thread (p90 and worst reported), charged by bytes and time.
- On a relocation no chunk of the arrival ring is shown late: the view waits for the ring, never for posing.
- A secret find and a room seen change no baked tile and start no re-pose or rebuild: only the edge mask (rows zeroed, banks
  and kit modules hidden in place).
- SideDraw's posing, model-fact learning and tile jobs are gone; no second path draws side pieces.

## Validation

- Python: tests for the 8c producer (stamps, the one-room edit, unchanged replay) and the 8ce exporter's index.
- Godot: side_draw_smoke, side_dial_smoke, earth_bank_smoke, variance_smoke rewritten on chunk data; forest_filler_smoke
  needed no port: it tests MapFiller and never used the side drawing code (no deleted API called).
- Visual: Capture rooms: 117089 6321.
- Measurement: upload ms a chunk and relocation ring from the perf tour.

## Decisions and evidence

- 2026-12-17 (worker): the brief assumed the bake could run the game's side posing as the probe did. It cannot: the bake may
  not reference src/runtime (architecture `split_edge`, enforced), ADR 0328 moves the bake to Python, and the posing reads
  model facts (fit, foot, palette check, tree heights per kit) from loaded meshes through about twenty runtime classes; the
  dial value (`SideDial.custom_of()`) depends on the posed height. Hence ADR 0415: Python step 8c decides model-free rows per
  tile (place, turn, size, colour, edge, variant, tree kind per kit, land under it, across direction, distance to the nearest
  opening, bank arrays and kit groups per edge); the game turns rows into ready buffers with model facts on worker threads
  during Loading. Board: no Bake reshaping session exists; the coordinator's view (f64a5e8bdb20): a separate step with its
  own stamps, checked against ADR 0140 and ADR 0328, recorded in an ADR.
- Plan in two worker jobs, one problem each (AGENTS principle 4):
  A. Bake: `bake/side_chunks/` (8c producer, 8ce exporter), recipe and folders rows, a Python port of the record decode,
     lines/across/nearest opening, bank arrays (BankMesh.arrays_of, value noise) and kit unpack; per-tile stamps; Python
     tests; proof on a scratch store copy: whole map, a one-room edit, an unchanged replay. Est. 1-1.5 days.
  B. Game: `SideChunks` reader and RAM fill (workers, nearest the login room first, model facts applied there), SideDraw's
     ring built from ready buffers (bytes and time a frame), edge masks for knowledge, posing and jobs deleted; the five
     smokes moved to chunk data; chunk materials in the shader warm-up; pictures 117089 and 6321; upload and relocation
     numbers. Est. 1.5-2 days. Needs A's file (from the scratch proof) for its pictures.
- Pictures equal need the Python port to match GDScript floats (banks' value noise, across fit); A proves it by comparing its
  rows with SideDraw's on the two windows before B starts.
- 2026-12-17 (Performance session): ADR 0415 accepted (no Bake reshaping session exists; the coordinator gave the same view).
- 2026-12-17 (worker A), details B must know: rows name edges, meshes and roles by name (renumbered tables wake no tile); a
  linear piece's variant stays the game's (it hashes the game's edge number); banks are arrays per edge (a knowledge mask hides a
  whole edge's bank; SideDraw merged a tile's edges into one field, so where two edges' caps overlap the ground and soil blend
  may differ slightly; not measured); kit groups carry each row's role (shell walls are masked by role and edge); the distance dial is not read
  (its value needs the posed height); every record of an edge the bake closed is included, the game's `SidePieces.of()`
  exclusions, shell gaps, light and lifted storeys are masks.

## Handoff / resume

Updated: 2026-12-17 Europe (session 4, review fixes)
Commit: see branch feat/world-chunks-1217
Implemented: step A. `bake/side_chunks/` (8c `produce.py`, 8ce `export.py`, `table.py` stamps, `rows.py` rows and tile blob,
`banks.py` the BankMesh port); recipe, release.sh and folders rows; `tests/test_side_chunks.py`; facts row `side_chunks.rows`.
Validation (scratch copy of the piece store and of the release's world files, no bake): whole map 6,475 tiles in 26 s (stamps
1.3 s), `side_chunks.bin` 26.2 MB; one-room edits: room 117089 (8 pieces) 1 tile in 1.2 s, room 5479 (112 pieces, banks) 2 tiles;
unchanged replay 0 tiles, 0.6 s, file not rewritten. Rows against SideDraw (Godot dump of its own functions): 45 tiles, 7,857 rows,
124 bank meshes (16,350 vertices), 2,005 kit groups and 320 kit lines all bit-equal. Proof tools in `<storage>/world-chunks-1217/compare/`.
Step B (WIP, session 1): `src/runtime/world/side_chunks.gd` reads `side_chunks.bin` (index and tile blobs); on the scratch file every
tile decodes whole and the totals equal the bake's own decoder (6,475 tiles, 565,001 rows, 1,277 banks, 114,115 kit groups, 25,726 lines;
270 ms single thread). `tests/side_chunks_read_smoke.gd` guards it. Design and the call-site list: `<storage>/world-chunks-1217/stepb-notes.md`.
Step B (WIP, session 2): `SideFill` (`src/runtime/world/side_fill.gd`) poses every tile on WorkerThreadPool at Loading, nearest the
login room first (decode and name, learn facts on the main thread, pose with the dial and variant pick at runtime); scratch file 6,475
tiles in 3.4 s. `SideDraw` keeps only the ring (uploads charged by bytes, about 1 MB a frame, released past reach plus a margin), per
tile edge masks (zeroed rows, bank visibility, kit rebuild only for changed edges; a secret find touches no posed data) and the
model helpers; its posing, tile jobs and rebuild-on-find are gone. Nodes (MultiMeshInstance3D per part, MeshInstance3D per bank), not
RenderingServer instances: DrawReach and FarField work on nodes. `tests/side_fill_smoke.gd` guards fill, parts and remask.
Step B (session 3): the smokes that called the deleted API pose from `side_chunks.bin` through `tests/side_fill_fixture.gd`
(side_draw, side_one_drawer, side_dial, variance, earth_bank); side_draw_smoke's wording check is gone. Model facts were learnt in
one frame (641 ms of a 766 ms Loading frame); SideFill now learns them in 6 ms slices (37 facts, the dearest about 40 ms); the
making stays on the main thread (ModelMeshes.keep, NatureMeshes, TerrainDressing, Palette and KitLoad are main-thread caches).
Dead code deleted: SideKitDraw.prepare/unpack/add_line/prime, SidePieces' record index (edge_ends, bank_offsets, kit batch column).
Facts row `side_chunks.rows` names its readers and draw checks (side_fill_smoke, side_draw_smoke check_filled).
Proof (session 3, no bake: a scratch world folder of the release plus a scratch `side_pieces.bin` and `side_chunks.bin`; GPU off
screen, preset full, two runs each of main and branch; tools and pictures in `<storage>/world-chunks-1217/stepb/`, numbers in
`<storage>/world-chunks-1217/stepb-notes.md`): pixels over 8/255 between main and branch at Bree 117089 0.14-0.20 % (noise floor,
the same build twice, 1.6-1.7 %), forest 6321 0.34-0.91 % (2.1-2.3 %), the bank overlap at 117326 (two edges' banks over one
another) 0.07-1.8 % (0.3-1.6 %): all within the noise. The run found kit meshes made inside a tile's upload unbudgeted (a 196 ms
Bree frame); the ring now primes them under its allowance: worst upload frame Bree 18 ms, forest 12, banks 13 (main 54-85, 30-35,
22-29); per tile Bree 8 ms (kit walls), forest 0.5 ms, banks 1 ms; releasing 76 tiles 5.5 ms in its worst frame. Relocations:
no late tiles (no upload after the window was quiet, no side job waiting); no leg's worst frame is side_draw's. Memory: the whole
map posed holds about 210 MB of Godot's static memory after Loading (RSS +410 MB) and stays held after releases (+150-170 MB at
the end, nothing growing). Loading: the fill takes 3.2-6.7 s on workers; Loading times (main 40.9/21.0 s, branch 45.7/14.0 s, cold
then warm caches) show no side cost above their noise.
Review fixes (session 4, `<storage>/reviews/feat655-review.md`; numbers in `<storage>/world-chunks-1217/stepb-notes.md`,
tools and pictures in `<storage>/world-chunks-1217/stepc/`): F1 7s puts each tile's side pieces in the store
(`bake/side_pieces/tile_pieces.py`, kind `side_tile:rec`: records named in the piece, kit batches, land under world tiles); 8c
reads only those pieces, no file and no file sums. F2 8c works from the store's changed-pieces queue: nothing moved, it stops
(5 ms); a moved piece wakes its 3 x 3 neighbourhood only (one-room edits: 1-2 tiles in under 0.1 s). F9 the code key is the
code 8c ran (Dirty, code_ran), not a hand list. Proof: the whole map from pieces is bit-equal to the earlier file. F3 kit
modules are built once a tile and masked in place. F7, F8 deleted. Upload: SideFill makes every mesh and material at Loading
(MAKING stage); a tile's hand-off is split into steps run at most 1 ms a frame plus one step: worst frame Bree 1.53 ms,
forest 1.11, bank corner 1.24 (p90 1.24 / 1.04 / 1.10; main 75-142 / 34-80 / 30-65 ms); no tile is near 1 MB (largest 155
KB), the cost was nodes, not bytes. Loading warm main 23.5 s, branch 13.3-19.1 s; the fill 13-16 s on workers and 6 ms main
slices. Pictures within the noise floor (acceptance above).
Open item, shader warm-up: PERF.126 part 2 (`perf/126-unheld-1217`, ADR 0419) has not landed; once it does, the chunk owner
(SideDraw) adds `static func warm_drawn()` with these kinds, needs start and place (tools/warm_kinds.sh picks them up):
banks: MeshInstance3D, ArrayMesh VERTEX|NORMAL|COLOR|INDEX, `SideDraw.material()` (MaterialLibrary.standard white,
VERTEX_COLOURS|MATTE); stand-in layers: MultiMeshInstance3D TRANSFORM_3D with colours, `SideDraw.material()`; dialled stand-ins:
the same with custom data, `SideDial.material()`; canopy pieces (crown, limb): MultiMesh with colours, `canopy_material()`
(Palette.foliage, crowned for crown); model layers: MultiMesh without colours, the model's own palette materials
(`in_palette()`, `leaves()` closing and not, `tree_mesh()`), with custom data when dialled; kit modules: SideKitDraw MultiMesh
TRANSFORM_3D, `material_of()` palette ShaderMaterial. Each MultiMesh kind is its own kind beside the plain mesh one.
Next action: land with a bake batch (8c/8ce write `side_chunks.bin`), then pictures on the release; `warm_drawn()` once PERF.126
part 2 lands.
Blockers / unverified: NEEDS BAKE (8c/8ce): until the release holds `side_chunks.bin` nothing is side-drawn and the side smokes
fail their "the bake folder holds side_chunks.bin" check.

### 2026-12-18 main merged (laptop Performance session), branch @ d2a1879f08

Main's FIX.963 (ADR 0331: the bake chooses each side piece's model, side_pieces.bin schema 2 with a variant byte) met
this branch's chunk path, which still chose models in the game (spot_pick, linear_pick, model_facts, rows.LINEAR). Ported:
rows.py copies the record's variant into the row's `pick` (a tree row keeps its seed), SideFill asks SideDraw.drawn_of,
pose_chunk takes no model list, the game's picking is deleted; side_chunks.bin VERSION 2; tile_pieces reads through
side_pieces_file.of_bytes. test_side_chunks checks the row carries the bake's variant. Gate: gate-feat655m on the test
machine (main is red on architecture_smoke, tools/house_census.py, not this branch). Still lands alone with cold+warm bakes.

## Carried over from PERF.137 (2026-12-21)

Laptop check: tiles in reach are complete when the view opens, at start and after a relocation (when filed 1.7-4.7 s late, all tiles 2.6-11.9 s); measured with the side probe. The user: "I said, I want everything to be loaded before we actually let player in." For relocation the user's later word of 2026-12-20 on instant zone entry governs.

## Independent review

Reviewer: an independent reviewer (not named), 2026-12-17. Judged SHA: bb2fe872b4. That is older than what landed: the landed commit 881bebc593 was made on top of it. Verdict: LAND, subject to the package bake with the three side and variance smokes green; after a HOLD. A board message of 2026-12-18 calls a later port new since this review. Original: <storage>/reviews/feat655-rereview.md.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
