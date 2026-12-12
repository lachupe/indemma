---
status: current
checked: 2026-12-11
---
# The Bake track

One document every session and worker on the bake reads: the goal, the rules, who owns what, where each step stands, what is
cleaned up, and where a worker's part is. Held by the Bake reshaping session; each owner marks its own rows on the branch that
makes them true.

The user, 2026-12-11: "Ok, can we have a proper Bake track, with goals set and sort of main topics marked. Also with the current
status collected. I want the sessions to come together and first of all clean their shit and slop up. Then I want to have a clear
baking, where no sudden files show up, where the steps work. And the status of migrations and work is properly tracked. every
worker knows the rules, the goal and where his part of work is."

The user, 2026-12-10, on what belongs here: "Take all bake tickets and place them in an extra track. Do not mix them with the rest
of FIX'es, PERF or feature tickets. I mean, bugs are to be handled with the rest, but i talk about user facing bugs, not orga or
process which we can work around." A bug a player can see stays with its group in [goals.md](goals.md).

## 1. The goal

[ADR 0328](../adr/0328-the-bake-inputs-python-transformers-pieces-in-the-store-exporters-at-t.md), the user's words:
"inputs -> transformator -> output / transformators in python / intermediate steps fully in database, not as files, not as json
files / all steps fully resumable / all steps support per-edit processing / only in the end we start exporting binary files, which
are optimized to be inhested by the game. Either as a full file, or to be able to quickly search and load portions. / No jsons, not
temporary outputs in json or bin / some steps are still godot, we are in the process of migrating. / all code responsible for one
specific step is as independent as possible."

## 2. Rules every worker gets

1. The goal above, verbatim, and [AGENTS.md](../../AGENTS.md): no comments in code, root causes only, tests guard rules not map state.
2. A step is single: its own release tag, its own row in `bake/folders.json`, its own folder in the release run (`bake/step_folders.py`), its own dirty set
   ([ADR 0314](../adr/0314-each-bake-step-owns-a-code-folder-and-each-kept-piece-is-keyed-by-the.md),
   ADR 0324 (lands with pkg28)).
3. A step writes pieces; one owner per piece kind; it never rewrites another step's output. Only the exporters at the end write files.
4. A step still in Godot hands over only inside `paths.handover(step)` (made at its start, gone at its end). Godot writes no store.
5. No second key scheme: no file cache with its own freshness rule, no input-file hash beside the step's record.
6. Workers never bake ([ADR 0140](../adr/0140-one-builder-batched-bakes.md)). One branch per piece of work, finished whole, checked
   inside (rule tests, fixture and scratch proofs); one gate and one bake at its end (the user, 2026-12-11: "Confirm internally, do
   not split it into 20 bake and 15 test runs").
7. Before a ported rule lands, its old copy is deleted in the same branch; a contract test or facts row forbids it coming back.
8. After a landing, the owner removes its worktrees, branches and scratch, and marks its rows here.

## 3. Owners and main topics

| Topic | Owner session | Tickets | Branch | State |
|---|---|---|---|---|
| The store, step rules, code folders and code sets | Bake reshaping | PERF.91, PERF.79, ADR 0314/0324 | main; perf/pkg28-cold | PERF.91 landed; code sets in pkg28 |
| Planes and faces speed | Bake reshaping | PERF.76, PERF.77 | perf/pkg28-cold | in pkg28 (bake failed verify: cause being found) |
| Ways and layout to Python, way facts as pieces | Bake reshaping | FEAT.586 | feat/ways-store | in progress, one branch to the end |
| Stages 1 and 2 into steps, file caches into the store | Bake reshaping | (to file) | — | after the ways and layout port |
| Room tiles on the store (ground, trees, props) | perf session | PERF.36 (with PERF.89, PERF.13) | perf/36-tiles-store | in progress |
| Cave shell file onto the RTL1 tables | Caves owner | (ticket being filed) | — | open |
| Landing, packages, the store push | Coordinator | — | — | pkg28 running, pkg29 next |
| Landing tool faults | Bake reshaping | FIX.1074 (landed); 3 more below | — | open |
| Piece kinds declared per step, story cache, sea cells | Bug Fixes | FIX.990, FIX.982, FIX.1059 | fix/990-codex, fix/982-codex, fix/1059-codex | pkg29 |
| way_rules.gd and ground_ways.gd fixes in flight | Bug Fixes, laptop | FIX.1042, FIX.1024 | fix/1042-codex | land first; then only the ways port touches those files |

## 4. Status, step by step (2026-12-12)

Goal points: **P** Python · **D** intermediates in the store only (no files between steps) · **R** resumable · **E** per edit · **X**
binary export only at the end · **I** code independent · **F** its own in/ and out/ folder (ADR 0346). `+` holds, `~` partly, `-` not
yet. Run: the step's own seconds in the cold bake of 2026-12-12 (an empty store, 3898 s in all; what each step does, reads and writes:
[the release steps](../current/bake-pipeline.md#the-release-steps-one-by-one-measured-2026-12-12)). The track's work is replacing the
Godot steps and taking the files out from between the steps.

| Tag | Step | Engine | Run | P | D | R | E | X | I | F | Work that closes it | State |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| begin | ingest | Python | — | + | + | + | + | + | + | + | — | holds |
| 1 | found pass 1 (Godot found tool) | Godot | not run | - | - | - | - | - | + | - | ways and layout port (the found derive); onto the folder rule (FEAT.605) | open; outside the folder rule |
| 1s | readings' sides | Python | not run | + | - | - | - | - | + | - | pieces instead of the committed JSON (FEAT.605) | open; outside the folder rule |
| 1m | Pandora match | Python | 5 s | + | - | + | - | - | + | + | a piece, not pandora_match.json | open |
| 1t | terrain facts | Godot | 96 s | - | - | + | - | - | + | + | port to Python; facts as pieces (FEAT.598) | open |
| 1r | relief | Python | 3 s | + | - | + | - | - | + | + | a piece, not relief.json | open |
| 2 | reading facts | Python | 14 s | + | ~ | + | + | - | + | + | stages read `fact` pieces, not `reading_facts.json` | open |
| 2p | people | Python | 6 s | + | ~ | + | + | - | + | + | stages read `people` pieces, not `people.json` | open |
| 3l | rooms layout | Godot | 94 s | - | ~ | + | + | - | + | + | layout port to Python (FEAT.599) | open |
| 3 | edges | Python | 813 s | + | ~ | + | + | - | + | + | stages read `edge` pieces (FEAT.517); the cold run in parallel (PERF.110) | open |
| 3r | rooms | Python | 53 s | + | ~ | + | + | - | + | + | stages read `room_fact` pieces | open |
| 4 | bake facts | Godot | 64 s | - | - | + | - | - | + | + | port to Python (FEAT.600) | open |
| 5 | stage 1, land (`tools/world_bake.py`) | Python | 745 s | + | ~ | + | ~ | - | ~ | + | file caches into the store; stage split into steps | open |
| 6e | edges on the land | Godot | 93 s | ~ | ~ | + | + | - | + | + | reads land pieces, not stage 1's files (FEAT.517); Godot part ported (FEAT.601) | open |
| 6c | cave shell's rooms | Python | 8 s | + | + | + | ~ | + | + | + | — | holds |
| 6w | ledges and way ends | Godot | 228 s | ~ | + | + | + | + | + | + | its layout run ported to Python (FEAT.599) | partly |
| 7 | stage 2, world | Python | 645 s | + | ~ | + | ~ | - | ~ | + | file caches into the store (FEAT.517); stage split (FEAT.604, waits for the user) | open |
| 8s | ways seated | Godot | 201 s | ~ | + | + | + | + | + | + | its layout run ported to Python (FEAT.599) | partly |
| 8w | way records | Python | 6 s | + | + | + | ~ | + | + | + | — | holds |
| 8 | found land, layout into the store | Godot | 102 s | - | ~ | + | ~ | + | + | + | layout port to Python (FEAT.599) | open |
| 8o | ground owners | Python | 5 s | + | - | + | - | - | + | + | pieces, binary export | open |
| 8i | land's inputs | Python | 10 s | + | + | + | + | + | + | + | — | holds |
| 8x | layout export | Python | 8 s | + | + | + | ~ | + | + | + | — | holds |
| 8f | far levels (Godot draws dirty tiles) | Godot | 368 s | ~ | + | + | + | + | + | + | drawing out of Godot (FEAT.602) | holds but Godot |
| 8t | room tiles | Godot shards | 177 s | - | + | + | + | + | + | + | port the producer to Python (FEAT.603) | partly |
| 8tp | room tiles packed | Python | 38 s | + | + | + | + | + | + | + | — | holds |
| 8te | room tiles export | Python | 1 s | + | + | + | + | + | + | + | — | holds |
| 9 | manifest and binary twins | Python | 7 s | + | ~ | + | - | - | + | + | exporters from pieces, not twins of JSON | open |
| 10 | verify | Python | 48 s | + | + | + | + | + | + | + | — | holds |

Done: the folder rule for all 26 release steps (F); ways and room tiles on the store (6w, 8s, 8w, 8t, 8tp, 8te). Open: 9 Godot steps to
replace (1t, 3l, 4, 6e, 6w, 8s, 8, 8f, 8t: 23.7 of the 65 minutes); 21 steps still hand files to later steps (D); per-edit for the
rest (E); step 7 split; steps 1 and 1s into the rule; props as a step (FEAT.606).

### Work, in order

| # | Work | Owner | Branch or ticket | State |
|---|---|---|---|---|
| 1 | Room tiles onto the store (8t, 8tp, export; trees, then props) | P | perf/36-tiles-store | done (trees); props open |
| 2 | One hand-over home for Godot steps (`paths.handover`), ignored by the read recorder | R | feat/ways-store 8e4851ea6e | done on the branch |
| 3 | Ways and layout to Python, way facts as per-room pieces, one export of the game's file | R | feat/ways-store | ways landed (v0.2.1); layout port open |
| 4 | Stages 1 and 2 read pieces, not the JSON exports | R | — | open |
| 5 | File caches into the store (cave shell tasks, coarse bodies, side plan, story shifts, stamp and constraints) | R | — | open |
| 6 | Stages 1 and 2 split into release steps; ledges in one pass | R | — | open |
| 7 | File keep and resume file sums deleted; every game file exported from pieces | R | — | open |
| — | Each step owns a code folder; a code set holds the code that ran and decides output (ADR 0314, 0324) | R | PERF.91 (main); perf/pkg28-cold | PERF.91 done; code sets in pkg28 |

## 5. Cleanup first, per session

Each owner removes what it left and marks the row. The census of 2026-12-11 (`<storage>/bake-review-1211/census-worktrees.tsv`):
99 worktrees on the test machine, 47 merged and clean, 47 unmerged; `storage/tmp` 17 GB, 7.8 GB of it failed bake runs.

| Owner | Leftovers | State |
|---|---|---|
| Bake reshaping | landed: worktrees perf91f, movednames, perf78, landtools, maintime, their branches, scratch perf78 | removed 2026-12-11 |
| Bake reshaping | held for pkg28: worktrees pkg28, codesets, perf76, perf77, waysport; scratch perf76, perf77 | after pkg28 lands |
| perf session | worktrees p95b, dimsync, p36own, libs-dim, tiles1, tiles2, tiles2b, tiles3, tiles4, tiles6b, tiles6c; scratch ghost-1211, ub-main-*, er-main-*, sc-p36 | removed 2026-12-11 |
| perf session | kept: tiles5 (= pkg28) until pkg28 lands; tiles6a until it merges into tiles-store; tilestore (active); storage/perf/tiles-1210 (PERF.36 evidence) until PERF.36 closes | held |
| east-temple session | worktrees doorfix, temple, templefix, two worker worktrees, 7 branches; storage/m75 | removed 2026-12-11 |
| east-temple session | kept: mume3d-hill (open temple batch), two running worker worktrees, mume3d-knowledge-temple (study), storage/temple-deep-1211 | held |
| Bug Fixes | merged worktrees | removed 2026-12-11 |
| Bug Fixes | kept: relfix (FIX.1089), mapreds (release runtime reds), relshape2 (FIX.1087/1090-1093, to port onto way_shapes.json after pkg28), 1083 (FIX.1083), codex-1042/982/1059/990 (pkg29; FIX.990 redone on the one-owner design), codex-1028 (FIX.1028, dirty, Codex at its limit); to check and remove: codex-1054, codex-936, codex-937f6 | held |
| Coordinator | the failed bake runs kept in the storage scratch (bake-failed); the rest of the census | open |
| Each other session | its rows of the census | open |

Code and data to clean (Bake reshaping unless named): the five file caches (cave shell tasks, coarse bodies, side plan, story
shifts, stamp and constraints) into the store; JSON hand-offs between steps (14 files, `bake/release.sh` paths) replaced by pieces;
`inputs/bake_input.json` (written, read by nothing) deleted; the room tiles' JSON lines (perf session, with perf/36-tiles-store).

## 6. No sudden files

The contract: every file the bake writes is declared by exactly one step row (`bake/folders.json`, `bake/shared/manifest.py`
OUTPUTS); a step writes no file outside its declared outputs and `paths.handover(step)`; `data/world` holds only declared outputs.
A check fails on any file a step writes or `data/world` holds that no row declares (to build: Bake reshaping, open). Until the
check exists, a worker lists every file its step writes in its hand-over.

## 7. How a worker finds its part

Its topic's row in section 3 names the owner and branch; its step's row in section 4 says what is missing; the ticket's
Handoff says where the last worker stopped; the owner's state note (named in the brief) has the exact next step.

## 8. Landing side (Coordinator)

Packages now: pkg28 (perf/pkg28-cold + fix/mandos-room, cold bake, failed verify, resume by hand after the fix); pkg29 (FIX.990,
FIX.1059, FIX.982, FIX.1042, FIX.1024, release map shape fixes, one small map edit as the proof that a small edit bakes only what it
touches). Rules for a bake package: hand over "PLEASE LAND branch @ SHA" after quick_gate and handover_check, read back from origin;
say NEEDS BAKE and which steps; one package, one bake; a map change carries its readings refresh and facts rows; new modules are listed
in `bake/folders.json`; on a first failure the coordinator lands by hand and the tool is fixed after. Open tool faults (Bake
reshaping): sync_checkout fails on a map-changing branch before its bake; land.sh under package_locks.sh deadlocks without
GODOT_SLOT_PACKAGE; land.sh --name refuses "/" and queued --after-package waiters are not ordered.

## 9. Open tickets of the track (sorted 2026-12-10)

### Process, docs, registry (77)

- FIX.365 (P0, open): The land code (room_planes, planes_faces) depends on Python's hash seed; make it order-independent
- FIX.791 (P0, open): Pipeline: only landed, changed, pictured tickets reach the user; a move carries what is tied to it (root cause, 2026-12-02)
- FIX.800 (P0, open): One fact, one writer: a registry of what the player sees and who decides it, the architecture map, and the copies deleted
- FIX.832 (P0, open): A hand row has a receipt: every hand line ends each bake taken, moved, waiting or dropped (Fable H2, 2026-12-03)
- FIX.833 (P0, open): Every exit of the map is one way record naming its far room (649 exits with none of their own)
- FEAT.469 (P1, open): ADR 0223 slice 2: a native fuzz of the core's telnet, GMCP and MCCP input in indemma-libs
- FEAT.471 (P1, open): ADR 0223 slice 6: the net_edge contract rule (no network parsing outside the decoders)
- FEAT.583 (P1, open): Status board: live ticket state in a state repo, topics as records, tool-written events, lost-items report, comms
- FIX.681 (P1, open): place_by_hand: a spec naming a space with only remove+evidence replaces the space's whole record
- FIX.762 (P1, open): found.json behind the rules: 40 spaces differ (found_equivalence, found_fresh, found_live_area red on main)
- FIX.802 (P1, open): Release builds are not reproducible: rebuilt DLLs and unchanged packs (murals, emaceart) change bytes, so every update re-downloads them
- FIX.803 (P1, open): A room's masonry has one owner: MasonryRule.of(); proven caves dressed as caves, no share limit
- FIX.930 (P1, open): A way's piece never sticks into a neighbour room (a rule test on made rooms, held at the map's 161)
- FIX.936 (P1, open): No input stamps on stored results: place readings' bundle_hash, the readings layers' input sums, people.json inputs, props digest (a pure ke
- FIX.937 (P1, open): FIX.915 follow-ups: the map hash still compared (F3), the forbid's hole (F4), adopt-by-match on the editor path (F5), mume: keys built by ha
- FEAT.114 (P2, open): Outdoor doors: fill door_families from door_look(), drop RoomDoors.made_of's reach into the catalogue, leaves for open-to-roofed and open-to
- FEAT.115 (P2, open): Retire the allowlisted height reads (height_source 69, placement_y 55) into src/ground
- FEAT.136 (P2, open): Review 2026-10-28, performance: 30 ticket drafts to split and run (PERF.1-30)
- FEAT.221 (P2, open): Props and terrain decided from room words at runtime move into the bake (the bake decides once)
- FEAT.404 (P2, open): Geometry ops leave the game: move them beside tools/geo_tool.gd; the runtime keeps only what #createticket and the props editor need
- FEAT.416 (P2, open): MMapper fork: merge upstream master into Indemma; its map shows when the user runs it
- FEAT.423 (P2, open): One home for our MMapper additions: the text parsing and the frontend protocol as libraries both MMapper builds use
- FEAT.533 (P2, open): Client guide for AI: one file made from the #help pages, and a Copy for AI button
- FEAT.562 (P2, open): 3D layout editor for the map overlay: layers, select and move rooms on the grid, drafts, mapedits highlighted, store a change for the bake
- FEAT.85 (P2, open): Context and modularity follow-ups from the optimize.md review (2026-10-21)
- FIX.316 (P2, open): Bug sweep 2026-10-28: the bugs a static review found in the bake, the rendering and the MMapper branch
- FIX.325 (P2, open): BAKE.15 — Delete the runtime paths the bake made obsolete: Source.COARSE, the detail-noise branch, noise.py's claim
- FIX.390 (P2, open): found_refresh refuses any hand move of the bridge room 118835 ('refused: under')
- FIX.445 (P2, open): Bake process: data files the Godot steps read are not stale inputs, and baked portal fields are dropped
- FIX.472 (P2, open): Live-play manual: run.sh timeout kills the driver; --no-profile skips the character's aliases
- FIX.502 (P2, open): Found rules' keep/cave merge ("one place found in 2 pieces") flips on unrelated hand edits
- FIX.563 (P2, open): found refresh on the ThinkPad: written_layers reads a gzipped layer as text; refusal over the last found.json commits
- FIX.605 (P2, open): Store files differ from asset-provenance.json hashes: 17 installed files (ruined wall kits and others) not pushed or not recorded
- FIX.683 (P2, open): verify_tickets room picker reads a file:line number as a room (FIX.317 'world_terrain.gdshader:646' -> room 646)
- FIX.737 (P2, open): Review every verify warning and counting limit (data/count_bands.json): which still mean a defect, which are stale, and lower or close each
- FIX.738 (P2, open): readings_materials.json is stale against its generator: 848 rooms drift worldwide
- FIX.745 (P2, open): tools/blender/meshy_finish.py defaults to flat shading and 256 px textures; the house rule is smooth at 1024 px (tools/meshy/family.json)
- FIX.755 (P2, open): readings_light.json has no freshness guard: its tints went stale against the region palettes (126 rooms)
- FIX.804 (P2, open): Remove the share and count ratchets; replace each with the rule it stands for
- FIX.808 (P2, open): What clears between the camera and the figure: one sight rule, not five tests
- FIX.809 (P2, open): Word and marker size on screen: one pixels-per-unit formula, not seven
- FIX.810 (P2, open): How tall a tree stands: one size table per growth class, not six ranges
- FIX.811 (P2, open): terrain.class: one owner for the terrain's class (walled, built or dug, plate, who draws a room); the 25 copies the room.sky forbid still kn
- FIX.840 (P2, open): Link edge: finds-upload and link-probe answers behind a decoder (audit C and E4)
- FIX.849 (P2, open): The game reads the in-place building model from the bake's record (FIX.797 follow-up)
- FIX.850 (P2, open): Rule output left in the hand layer: house_in_place flags, wave space lines and joins (FIX.797 H1 follow-up)
- FIX.869 (P2, open): Dead tangents after FIX.529: ensure_tangents in ~20 .glb.import files and the ARRAY_TANGENT carriers (imported_source, nature_kit, shader_wa
- FIX.875 (P2, open): Input guards: plain sys.exit and SystemExit guards in bake/ join the contract (each in GUARDS or an allowlist with a reason, ratchet down)
- FIX.876 (P2, open): gate_auto.py asks stale.py --decide instead of running release.sh --probe itself (one owner of the probe)
- FIX.877 (P2, open): Bake probe from gates: measure release.sh --probe once, note its Godot memory outside the gate's slot count in the manual
- FIX.881 (P2, open): A release that fails in its stage 1 (step 5, or the stage-1 file checks) still loses everything: the next release bakes from read
- FIX.882 (P2, open): world_bake.py names its snapshot run when it creates it: a second failure inside planes otherwise costs stage 2 from fine_field
- FIX.883 (P2, open): A release whose verify failed after a complete bake keeps a normal release state, so a height or reach-bounded fix bakes only its tiles
- FIX.884 (P2, open): A release killed by SIGKILL, a reboot or a wedge leaves only state.json.running: a per-step marker lets the resume continue it
- FIX.885 (P2, open): Code first run in solve..fine_field restarts stage 1 on story shifts made by the old code: count_from for code stages
- FIX.927 (P2, open): Exit corrections in one language only: drop_no_exits() is GDScript; one corrections table for both (seeding step 2)
- FIX.950 (P2, open): A headless probe whose scripts do not compile still opens the world scene and loops errors
- FIX.961 (P2, open): Rule engine hygiene
- FIX.964 (P2, open): 186 installed models are drawn by nothing (the asset list counts them as named): place, mark superseded or reject, by kit
- FIX.972 (P2, needs-verification): Possible stale-input hole: bake/water/mouth_water.py opens three data files no input key carries
- FIX.973 (P2, open): The split only: the edges port's hidden closure equals the found one on all 149 secret faces
- FIX.995 (P2, needs-verification): A hand reading that moves no height re-solves every height window
- FIX.997 (P2, open): Capture views per ticket: a record line for side, low and eye views (the plan only takes orbit views from above)
- PERF.25 (P2, open): a review of every imported kit: what is used, what is loaded, what goes
- PERF.34 (P2, open): PERF overview: the performance programme, findings, decisions and the ticket map
- PERF.46 (P2, open): perf_tour runs the Mobile renderer by default: Forward+ features (Lighting rows) measure nothing
- FEAT.165 (P3, open): Editor preview of a height statement before the bake
- FIX.359 (P3, open): The bake rewrites sea_mask.json without its _comment, format and made fields
- FIX.886 (P3, open): A keep state and a manifest without a key compare None == None in keep_for and heights_only: write a non-None marker
- FIX.938 (P3, open): land_package's 'kept N newer hand lines' counts the whole apply.log, which resumes append to (1, 2, 3, 4 for one line)
- FIX.949 (P3, open): No closing piece in a door's opening: empty the door-opening ratchet
- FIX.980 (P3, open): Capture set-up for found and unfound secret exits: a profile line the capture console accepts
- FIX.982 (P3, open): The story cache never keeps shifts: every pass forks its window workers and a fork is marked unseen
- FIX.983 (P3, open): Later bake passes' height windows key on the first pass's parent reads: read recording stops after the first fork
- FIX.988 (P3, open): World files not byte-stable: ways.json.gz, side_ways.json.gz and room_land.json.gz carry the gzip header's time (write them with mtime=0)
- FIX.989 (P3, open): planes_faces.json ships per-tile timing and seconds fields: timings belong in the log, not a shipped file (the FIX.975 class)
- FIX.990 (P3, open): Piece store: drop kinds no step owns

### Landing, gates, tests (74)

- FEAT.460 (P1, open): One capture session drives the game: go to a room, set the camera, take pictures, and answer who decided what
- FIX.1037 (P1, open): The slot queue stalls on a command that wraps a slot-taking run in a slot; charges of ended processes stay in the slot folder
- FIX.1038 (P1, open): A red that main shares does not block a branch's gate; quick_gate with named tests runs only them
- FIX.1050 (P1, open): Main red: spaces_index_smoke: ceilings of 117697 and 117641 hidden 5 frames into first person
- FIX.1051 (P1, open): Main red: local_spaces_smoke: the game loads the live world_overlay.json, not the test's layers
- FIX.1052 (P1, open): Main red: local_spaces_smoke: pick on high-in-a-tree at 117063 lands on room 118054
- FIX.1053 (P1, needs-verification): Main red: smial_roofs_smoke: turf lids come out thatch, shingles or slate after rip-out cut 14
- FIX.1054 (P1, open): Main red: upper_storey_town_smoke: surround at storey 1 and 22047's earth wall top 3.50 over its floor
- FIX.373 (P1, needs-verification): Quick bake: surface.json plates carry no rim; height_invariants_smoke@quick fails in pillar_plates
- FIX.559 (P1, open): Four fast-tier smokes red on main, uncached: wall_kits, door_words, outdoor_doors, unit_frame
- FIX.725 (P1, open): stairs_smoke red on main: ways up in tunnels and caverns reach about 5, not a storey (105740, 105370, 100835)
- FIX.746 (P1, open): Map tier red on main: 36 tests fail with every file present (found by the FEAT.440 release-checkout run, 2026-11-30)
- FIX.763 (P1, open): Map tier: footing reds on the land (placement_contract boulders sunk on slopes, room_mobs, redhorn steps, terrain mask, forest band)
- FIX.766 (P1, open): Map tier: materials reds (readings_places Escape Route masonry, lava over its floor 116600)
- FIX.767 (P1, open): Map tier: content and layout reds outside the blocks (hand table:feast, orc chest, figures in stairwells, first person, region, rectangles b
- FIX.841 (P1, open): The story breaks walked steps and stated drops on the Redhorn road (redhorn_pass_smoke red)
- FIX.895 (P1, open): terrain_smoke R2c red on main: one cell of the surface mask is not its room's (after bake1204; FIX.807's decks a suspect)
- FEAT.134 (P2, open): Review 2026-10-28, tests: 18 ticket drafts to split and run (TEST.1-18)
- FEAT.135 (P2, open): Review 2026-10-28, agentic development: 15 ticket drafts to split and run (AGT.1-15)
- FEAT.154 (P2, open): Performance advisers 2026-10-29: shader variant defines and the draw-compile gate, import-cache pruning (813 MB main, ~68 GB worktrees), GPU
- FEAT.181 (P2, open): The map tier faster: less start-up per test, longest tests first
- FEAT.311 (P2, open): Fast development cycle: local bake by changed tiles, land the verified trial
- FEAT.389 (P2, open): Pilot batch recovery on three ordinary landing packages
- FEAT.403 (P2, needs-verification): Props editor: the Codex review's small fixes (guide, search by shown names, clear Reset room and Put back)
- FEAT.421 (P2, open): Live captures go to the project's Worker (upload from user://captures)
- FEAT.430 (P2, open): Room props tool for agents: show, swap, add, pin and remove props with a before/after preview, and a check against silent losses
- FEAT.499 (P2, open): Capture: #cam way up|down aims the eyes at a way's opening in the room
- FEAT.591 (P2, open): Godot slots in lanes by kind of work (tests, screenshots, bake, landing), each with its own queue
- FIX.1034 (P2, open): Map-tier tests lay the map with the bake's pipeline and draw it with the game's readers: elven lids (4 false reds), lava and roads (errors)
- FIX.1036 (P2, needs-verification): door_ways_down_smoke: 12926's hidden way down is checked with discovery off, where the game knows every secret
- FIX.1042 (P2, open): way_placement_smoke red on main: a stale stacked-pair check and default ways in the south half
- FIX.1044 (P2, needs-verification): ground_model_smoke and ground_jobs_stress_smoke reach SecretWays' private caches (stale _sensitive, red on main)
- FIX.1049 (P2, open): Removing a worktree leaves its bake store and kept states behind (<storage>/bake-store/<checkout>/, GBs)
- FIX.1055 (P2, open): input_routing_smoke red on main: calls InputBindings.lay([], "classic") after FEAT.575 dropped the preset; four focus checks fail before it
- FIX.1056 (P2, needs-verification): ground_jobs_stress_smoke: no room of level 0 in the box round 4657 has a road width in the baked ground table (after pkg16's layout through 
- FIX.242 (P2, open): waterfront_smoke: 4015 keeps its walls passes only from earlier checks' window state
- FIX.251 (P2, open): offline_avatar_smoke aborts the shared runner's Godot at exit (exit 134)
- FIX.258 (P2, open): body_scale_smoke flaky under load: Into the Pony's door crossing counts frames
- FIX.259 (P2, open): mapedit_request_smoke crashes in the editor's clash code under a full gate, passes alone
- FIX.306 (P2, open): TEST.1: one Python test runner and a picker that reaches tests by imports, not words
- FIX.331 (P2, open): Four map smokes still expect the word-made props after FEAT.126 stage 3 (stairs, room_mobs, lamp_spacing, redhorn_pass)
- FIX.332 (P2, open): props_smoke counts shelves and benches the reread no longer places (1765, 38115)
- FIX.336 (P2, open): test_native_cache's broken-kernel test fails after test_bake_speedups in one process (test order dependence)
- FIX.383 (P2, open): Tests: rewrite the remaining map-pinning tests as rules (room_mobs, redhorn_pass, notables, stairs/height_invariants pins, place_reading lis
- FIX.386 (P2, open): Tests: fix or delete the cases that are always skipped or cannot fail (quick_gate strace cases, surface_native, water_flume/water_sheet SKIP
- FIX.588 (P2, open): Verifier red: python_unittests: desolation model pictures break the import rule; the stand-in catalogue names removed portal_icon functions
- FIX.611 (P2, open): reach_preload_smoke kept a red mark from 2026-10-09: nightly tests are never rerun by the verifier, so it never clears
- FIX.617 (P2, open): Verifier reds at 49bddaab8: stand-in owner, relocation spot, Redhorn pass order, found bake lag, sea-cliff drawer
- FIX.643 (P2, open): map_smoke fails 'Full map loaded asynchronously' under a renderer (headless passes)
- FIX.644 (P2, open): terrain_smoke hangs early in its checks under a renderer (killed at 900 s, no shot reached)
- FIX.687 (P2, parked): test_gem_fit judges gem rows on the last baked world: a row whose rooms the branch moves (layout/found) is refused before the package bake
- FIX.690 (P2, open): doors_smoke: three lid/slab checks fail on main (cloth lid at 120, seamless door 140, one-sided secret 160)
- FIX.723 (P2, open): A worktree's setup takes a new store pack from a main checkout that has not pulled it (emaceart, 0 of 431)
- FIX.769 (P2, open): store.sh pull leaves files a new pack version dropped: take them away (kept set first)
- FIX.786 (P2, open): props_smoke red on main: a lamp hung in a cave room read against the flat grid, not the shell's floor it stands on (116785)
- FIX.812 (P2, open): MMapper test TestClient::defaultCharacterEncodingIsUtf8 reads the real user config (~/.config/MUME); a test must not
- FIX.891 (P2, open): tools/remote_gate.sh cannot run on the test machine: its test checkout ~/mume/indemma-tests does not exist
- FIX.899 (P2, open): Gate tokens: a FIFO in quick_gate.sh, at most 3 worktrees gating at once, 1 while a package gates
- FIX.901 (P2, open): Gate slot rules A, B, C (Fable test-startup)
- FIX.968 (P2, open): Map tier: six reds new since v0.0.1 (kraken pin, geo_tool keys, eagle width, portal on water, sea floor waves, stacked ways)
- FIX.986 (P2, open): Four fast smokes fail alone on LEAK: the exit walk stops before the script keeper again (FIX.165 returns); prove reds FIX.818/862/864, FEAT.
- FEAT.264 (P3, open): Live-play driver: modifier chords, right click, GMCP log, sent lines
- FEAT.315 (P3, open): Parallel Python test jobs set per machine (PYTHON_JOBS in machine.conf)
- FEAT.388 (P3, open): Measure and safely reuse unchanged release edges
- FEAT.390 (P3, open): Profile repeated post-bake test work before changing phase selection
- FIX.1028 (P3, open): The light, sky and lamp rules are unguarded: their test's made-up maps are never baked (56 checks)
- FIX.1029 (P3, open): The prop rules are unguarded: their test's made-up maps are never baked and are edited between checks (17 checks)
- FIX.1030 (P3, open): The one-drawer-per-side test stops at a script error: it asks the removed Godot edge producer for its table's stamp
- FIX.1031 (P3, open): The layout loader's reference copy in its test is out of step: no place_people meta, and no room reads as a bridge deck
- FIX.1045 (P3, open): test_status_messages: teardown rmtree races a git process in the temp store (Directory not empty on .git)
- FIX.1046 (P3, needs-verification): get_meta(name, null) logs an error when the meta is missing (settle errors on every carried-light change)
- FIX.361 (P3, open): No test keeps the mapper's social lines in step with data/socials/socials.json
- FIX.718 (P3, open): MMapper TestClient::defaultCharacterEncodingIsUtf8 reads the user's real config
- FIX.770 (P3, needs-verification): indemma-libs Debug build does not link: _GLIBCXX_DEBUG only in mumecore, not mumetext/mumesync

### Bake pipeline and speed (30)

- FEAT.586 (P0, open): The bake is Python: every Godot step ported, steps talk through the store, the last step writes the game's binaries
- PERF.48 (P0, open): The world bake much faster: cave shell pooled, exact savings, empty-reach landings bake nothing, content keys, C++ where it keeps bytes
- PERF.51 (P0, open): The overlay is merged once, not in every Godot
- FEAT.360 (P1, open): Miniature wall detectors: four classes counted from the shipped world (batch D1)
- FEAT.361 (P1, open): Miniature wall detectors as bake-verify warn bands (FEAT.360 classes a-d into data/count_bands.json)
- FEAT.516 (P1, open): Piece store slice 2: edges as pieces, edges.json.gz from one Python exporter, the rooms mode and edges_merge deleted (option A)
- FEAT.517 (P1, open): Every bake step's output in the piece store: cold store bake == plain bake, the change log per kind
- FEAT.518 (P1, open): Heights on a 1/1024 grid, local re-solve, per-part stops and a tolerance compare: the spread of a height edit stops under a threshold
- PERF.76 (P1, open): Planes and faces follow the 8-cell tile decision (ADR 0261): stage 2 redoes what the ledges touch, not 59 of 62 tiles
- PERF.77 (P1, open): Planes and faces: the whole-map passes after the tiles run per piece on the pool, not on one core
- PERF.78 (P1, open): Cave shell: tasks read back from the piece store, and the largest tasks split
- PERF.79 (P1, open): A bake with unchanged inputs replays in seconds: stage 1 and stage 2 still take 15 minutes
- PERF.80 (P1, open): A package resume re-runs only what its fix touched, not preflight and the whole gate
- PERF.82 (P1, open): A landing imports only when something to import changed; a text-only landing waits for no Godot slot
- FEAT.150 (P2, open): PERF S1: LandBake re-bakes only the chunks a change touches (PERF.1 narrowed)
- FEAT.163 (P2, open): Incremental release bake: start at the earliest changed stage, re-solve only the touched tiles
- FEAT.180 (P2, open): FEAT.126 rr-8: a full fresh reread of whole rooms with a refined prompt
- FEAT.205 (P2, open): Sides: a sides-only recheck of side_pieces and T0-T9 on the last trial's cached planes
- FEAT.207 (P2, open): The land bake re-bakes only what an edit reaches: a hand edit's impact assessed per place, not the whole map
- FEAT.223 (P2, open): The planes stage's global parts by area: a one-room edit bakes in minutes
- FEAT.225 (P2, open): Reading v2: map facts, neighbourhood compiler, lc-2 room reading, group and area readings
- FEAT.275 (P2, open): S2 Fallback census with a ratchet, and 'fallback' shown in the room panel's Drawn line
- FEAT.277 (P2, open): S6 Missing-lines census: rank the nouns in the rooms' Missing lines to choose the next rules and models by count
- FEAT.515 (P2, open): Reading facts: a drawn check (the drawn land's rises between two rooms agree with the held reading facts' orders)
- FEAT.53 (P2, open): Nightly visual checks of accepted places, starting with the Great Gates (MAPEDIT.13)
- PERF.58 (P2, needs-verification): Tests that re-lay the layout free the old one and give memory back (found_equivalence, ground_model, adopt_overlay, layout_pipeline)
- PERF.59 (P2, needs-verification): Read-only map tests share one loaded world (a world product held for the process)
- FEAT.182 (P3, open): Planes tiles in parity order: a 4-deep chain instead of 23 (changes the land once)
- FEAT.502 (P3, open): Nightly audit of code_stages: sys.setprofile records the first stage each bake function runs in, fails where code_stages says later
- FEAT.70 (P3, parked): Finish the sides readings (groups B, C, the rest) - TOKEN HEAVY

### Store, machines, assets (10)

- FEAT.178 (P2, open): Models wanted: one list of buildings and icons the map needs but has no model for
- FEAT.428 (P2, open): Asset atlas: a picture for every installed piece, so a scene picture can be matched against our models
- FEAT.440 (P2, open): Store split (library, release, closed), in-use census, one base plus one delta on R2, zstd, import/check/checkout/install skills (ADR 0193)
- FEAT.448 (P2, open): Indemma: rename the repositories and start the public ones with fresh history
- FEAT.449 (P2, open): coordinator_status.sh prints the current coordinator (holder line, --claim)
- FEAT.452 (P2, open): Indemma: rename the 34 indemma-* skills in the rename freeze
- FEAT.474 (P2, open): One catalogue for every building model: TownKit and SmialModel house files get imported_pieces rows (FIX.797 3c-2 B)
- FEAT.507 (P2, open): Asset usage audit: which models ship but are unused, where an old model is used though a newer generated one exists, and what can be thrown 
- FEAT.508 (P2, open): Pool membership is a field of the made-for binding: a model's file name no longer decides which archetype pool draws it
- FEAT.509 (P3, open): Rename the made-for library models after the mobs they were made for (after pool membership as data), with the next update's creatures pack
