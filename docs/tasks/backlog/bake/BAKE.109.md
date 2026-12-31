---
id: "BAKE.109"
kind: "bake"
status: "done"
priority: "P1"
area: "perf"
renamed_from: ["PERF.79"]
owner: "unassigned"
user_word: {"quote": "YES", "day": "2026-12-31", "source": "session Performance tickets, answer to: may I close the 20 finished bake tickets?", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
---

# BAKE.109 — A bake with unchanged inputs replays in seconds: stage 1 and stage 2 still take 15 minutes
## Goal and scope

The resume of package huntbake changed one line of `bake/tools/verify.py` and no bake input. The early steps replayed (rooms
layout 410 s to 3 s, edges 245 s to 34 s), but the land did not: stage 1 took 480 s (766 s cold), edges on the land 211 s (234 s),
stage 2 421 s (801 s). With unchanged inputs all three should read their results back in seconds.

Wanted: find which parts ran again and why (in the first run's stage 1 the story cache said "a pass forked a worker, whose code
the record does not see: nothing kept"; the stamp and the constraints had "no state kept"), and make each a kept piece with
its true inputs as the key. A verify-only or tool-only change must not move any bake step's key.

Owned paths: `bake/call_cache.py`, `bake/recipe.py`, `bake/needs.py`, the stages' keep code.

Fact and owner: none new.

## Acceptance

- Two release bakes in a row with the same inputs: the second runs no solve; every step reports what it read back.
- A change to `bake/tools/verify.py` alone re-runs the verify and nothing before it.
- The table of steps (cold, replay) is written into this ticket.

## Validation

`tests/test_bake_stale.py` and the call cache's tests; the proof on the files of a kept bake, byte for byte where nothing shall change; the reviewed branch rides in the next normal bake (ADR 0524); timings warn, never fail.

## Decisions and evidence

Evidence: the release bake of package huntbake, 2026-12-09 on the test machine (12 cores, 30 GB): step logs `<storage>/bake-logs/20261209-182545-world` (first run, 48 min) and `<storage>/bake-logs/20261209-192609-world` (the resume, inputs unchanged). Related: PERF.76 (the planes tiles), PERF.78 (the cave shell).

## What re-ran on the resume, and why (2026-12-10, branch perf/79-replay)

Read from the huntbake resume's step logs and pkg16bake's (`<storage>/bake-logs/20261210-*`: 025950 and 034956 bake the same
inputs, 0 of 62 planes tiles dirty) and from the piece store's height-window pieces. Seconds are stage 1 / stage 2 of the resume.

| Step / part | cold s | resume s | why it re-ran | fix (this branch) |
|---|---|---|---|---|
| story passes 1-2 (stage 1) | ~80 | ~75 | the story cache never kept: "a pass forked a worker" (the height windows solve on forked workers) | the Recorder sees forked workers (each child's first-run code files through the record's spool); a window read back hands the record its solve's code (kept in the window piece) |
| height windows, 3 passes x 11 | ~70 | ~70 | every window piece missed: its reads named `rooms.var`, the twin beside the handed rooms file, by its scratch path (gone next release); the story cache's folder was a read too | reads name a scratch file beside a handed file by the handed name (`arg:edges/../rooms.var`); the keyed caches, the store and the keeps are no reads; an import folder's listing is no read |
| fine stamp, surface before notch, constraints | 23 + 67 + 10 | the same | "no state kept ... nothing kept before": the keep folder was the release's scratch (`$work/surface`), removed with it; KEEP=1 let stage 2's paint evict stage 1's constraints | states kept beside the piece store (`paths.bake_keep()`), `--surface-resume` and the recipe's `resume` removed; constraints keep 2 |
| edges on the land (Godot) | 234 | 211 | every question asked of Godot each run, no key | answers kept under the key of what they answer (step code, input sums with the map, every land file but the run's records: manifest.json left out, planes_faces.json without its clocks (`timing`, `*seconds`), and the questions; a mistake asks Godot again; same key: no Godot. Each step-6 command logs to its own file (step6.log was overwritten) |
| side plan / coarse bodies (call cache) | 19+16 / 13+10 | the same | call_cache keyed every file by its absolute path, and the plans read the release's scratch (`$work/inputs/edges*.json.gz`, `$work/land`): no entry matched the next release. (Coarse bodies do not rewrite a file they read: they read the edge table and write out/edges.json.gz, which the side plan reads; the earlier note was wrong.) | the call cache names a file by its role (map, edges, overlays, out, record) and its bytes, a scratch file beside a role by `role/../name`; a plan kept in one release reads back in the next |
| planes stage (s1 169-181 replayed, s2 164-174), side_pieces.after_planes 99-119, paint 25, cover 12, cave shell 47 | | the same | tiles and pieces replay, but each stage's global passes (join 83 s, word cliffs, face kinds) have no key | PERF.76/77 |
| Godot steps: bake input 52, ways 78-93, seat 76-82, found land 83-88 | | the same | no key | FEAT.586 |

Expected replay of two release bakes with the same inputs once this lands (the landing's cold + warm bake proves it): story passes 0
(read back), windows 11/11 read back, stamp/surface/constraints read back, coarse bodies and side plan read back from the call cache
in both stages, edges on the land read back (no Godot); about 75 + 70 + 100 s off stage 1, 45 s off the two stages' plans, 200 s off
step 6. The planes stage and the after-planes passes are PERF.76/77; the Godot steps FEAT.586.

What a kept state's key holds (the review of 2026-12-10, H1/M2): the code with its C and C++ kernels (manifest.code_and_kernels(), one
list for code_key() and every kept state), the
handed values, and beside the key the data files the making and the process before it read (the process recording runs for the whole bake), its forked workers' reads included
(bake/reads.py Recording's spool; reads.data_fingerprint(), checked with reads.unchanged() before a read back). The story cache keys its
data on those recorded reads alone (its INPUTS-tag sums are gone; handed files by their bytes). A miss names the files that read otherwise. Half-written states of a
killed bake are swept at the next save.

Steps start clean, from clean inputs: a read back under an exact key of all true inputs is no warm start (docs/current/bake-pipeline.md,
"Steps start clean"; the coordinator, 2026-12-10). A change to `bake/tools/verify.py` alone moves no
step key (no step graph holds a bake tool: tests/test_bake_manifest.py) and no window or story key.

## Resume of a failed bake

How a failed warm bake resumes on the cold bake's results (the user's rule: every step single and resumable). Run the same command
again: `bake/release.sh --run` (a package: `tools/land_package.sh --resume NAME [BRANCH...]`, which runs the release again). Every step
runs again and reads back what the inputs did not move; nothing is resumed from the dead release's scratch (`$work`, removed when it
ends and swept at the next start). What is kept, and where:
- the piece store `<storage>/bake-store/<checkout>/pieces.sqlite` (bake/paths.py bake_store()): the transformers' pieces (reading facts,
  people, rooms layout, edges, rooms), the height windows per pass (solve_regions.land.<pass>), the surface, planes, paint and join
  tiles, the side pieces' keys, the land's answers of the edges with their key (land_answer, land_asked), the verify's verdicts;
- the kept states `<storage>/bake-store/<checkout>/keep/` (bake_keep()): the surface before the notch, `stamp/`, `constraints/`, each
  with its parts and the reads of its making;
- the caches `<storage>/cache/` (bake/paths.py cache()): `bake-story` (the story passes' shifts), `bake-calls/side_compose` and
  `bake-calls/coarse_bodies`, `bake-tasks/cave-shell`, the Arda entry, the mountains' field, the native kernels.
What runs again in a resume: the Godot steps (bake input, ways, seat, found land: FEAT.586) and the whole-map passes above the tiles
(planes join, after-planes: BAKE.108/BAKE.164). A step that failed half way kept nothing it had not committed: the store writes a step's
pieces in one transaction, a kept state is written whole and renamed (a killed one's `.part` is swept at the next save).

## Handoff / resume

Updated: 2026-12-10
Commit: branch perf/79-replay
Implemented: keeps beside the store; story cache sees forked workers and read-back windows; window reads and call-cache files named by role; edge-land answers keyed on the land's content
Validation: tests/test_bake_replay_keeps.py, test_call_cache.py, test_warm_read_back.py (Replay), test_story_cache.py, test_transform_edge_land.py, test_bake_manifest.py
Resume: a failed warm bake runs `bake/release.sh --run` again (a package: `tools/land_package.sh --resume NAME`); what it reads back and from where: "Resume of a failed bake" above.
Next action: the landing's cold + warm release bake shows the table's expected replay; planes and after-planes go to BAKE.108/BAKE.164
Blockers / unverified: disk (the store folder outlives its worktree: FIX.1049): the kept states take about 1.45 GB a release-baking checkout (surface 777 MB, stamp 228 MB, constraints 2 x ~220 MB, measured on pkg17bake's stage 1); no bake run (workers do not bake); the edge-land key leaves out only manifest.json and planes_faces.json's clocks

## One-room experiment, 2026-12-14

The burial mound move (MAPEDIT.1328) landed at 6e664f4c3c. The 32 completed steps took 1,735.2 seconds compared with 4,118.7 for the earlier tower edit and 3,212.8 for the world-stage baseline. These are step runtimes, excluding checks and push. The mound run was interrupted to fix two broad invalidations. It does not answer the unchanged replay acceptance test.

- Prop decisions (e1e04f4c44) now ignore a placement that leaves the effective hand rules unchanged. Applying and reversing this move on the warmed store triggered zero calls. All 60,115 hashes matched.
- The far draw (49dfce90be) now keeps temporary renderer outputs through the dependency check. Previously a missing code record forced all 678 tiles cold even with identical input windows. After one recovery draw the real GPU plan named zero of 678 tiles.
- Layout runs globally. The edge producer reused 30,056 room results, but reconstructed and resubmitted 343,254 records to the store to change three. The next step laid out all 20,944 face answers because the hand placement file is in one shared key. Changing only that file digest reproduced the two journal hashes exactly. Zero answers changed. Room tiles checked 55,590 stamps, produced 101 families in 50 rooms within the rescaled frame and changed five payloads in two rooms.
- The stage 5 and 7 terrain tile solvers reused all 196 tiles each. The joins still took 89.0 and 86.4 seconds. The extra floor passes and 26.9-second fine stamp were traced to the coordinates of a room in a separate frame. Follow-up branch bake/surface-settle-input at 197f2b1b3d narrows the settlement cells. The real map keys held across the edit and changed for a control move on the surface. Its time saving is unmeasured.
- A fresh release starts with no completed step records. On resume, a group sequence or output file difference can move a step key even when the terrain is identical. The planes_faces.json reports parsed equal but differed in object member order. Track these separately from real changed content when measuring the next replay.

The test machine has the 32-row timing and change tables under storage/bake-split/mound1328 in comparison.md and change-detection.md, with both sets of step records, controls and why-land.md. Next measure the same release twice with the corrected keys, then skip unchanged work around the tile solvers without losing changes to water, paths and mouths.

## Change queue requirement, 2026-12-14

The user clarified the original queue design in ADR 0256. “So that each next step KNOWS what to do based on the previous steps outputs.” “No scanning, no recalculating to find out that something did not change etc”

Measure this before the work, not only after writing results. A warm consumer with no relevant changes should do zero domain work and enumerate no unchanged inputs to discover that. Use the existing indexed changed keys since the consumer's own cursor. Map them to dependent work through stored reverse reads and scoped membership, including old and new footprints, empty locations, removals and changed neighbours. Feed forward only changed output keys. Keep cache bookkeeping separate from payload dependencies. Advance the cursor atomically with outputs and dependency changes, so interruption and retry lose no work. Keep genuinely global inputs explicit and report their reason.

For the mound case measure inputs visited, calls scheduled, outputs offered to the store and changed values separately. Test the edit, undo, a second unchanged run and a stopped consumer against a clean bake. The next boundary is layout to edges to land. A full table built to determine which three entries moved does not meet the requirement.

## Isolated replay on the test machine, 2026-12-15

The burial mound edit and its undo matched the full layout across all six layout piece kinds.
Step 3l submitted 59 records, including three connections, and changed 56 in one portal frame.
The edit through 3r matched the saved 21 piece groups and both room export hashes. The edge step
submitted three changes. With the verified land held, 6e checked one changed question list and
issued zero land or face queries. The warm setup in 3l still places the map. This remains open.

The user also wants code edits tested separately and local work to avoid slowing full layout.
Test launcher, tool, calculation and shared rule edits independently against the recorded dependencies.

## Single edits and calculation boundaries, 2026-12-15

Isolated on the test machine at 588a27e626. The burial mound move and undo each took 22 s
through room export. A pinned portal with a detached floor now uses the affected frame and
connections. Layout computed 56 records in 1.2 s, edges computed three and room export
encoded one row. With the verified land held, 6e checked one changed list and asked no
land or face questions. Step 6c skipped both ways. An independent membership calculation
matched all 3,743 rooms, their owners and all 602 frames.

Removing one local placement inside the rotten tree took 37 s through room export and
restoring it took 40 s. Shared floors still need full layout preparation. The edit
submitted three layout records, thirteen edge records and two updated room rows.
Independent forced rebuilds of 3l, 3 and 3r computed 32,051, 343,255 and 60,114 records.
Each produced zero changes and matched all 21 saved groups and both room export files.
An ordinary replay then kept all nine early steps. The new private river record is checked
separately against the full layout. Full layout measured 48 s on the mound and 59 s on
the tree while the gate ran. These are isolated stage timings, not release timings.

Editing the dry layout producer used to invalidate 6e. Its placement and seating calculation
now lives in solve.py. The producer selects 3l alone in the measured set, and the shared
calculation selects 3l and 6e. A people producer diagnostic and its undo each ran 2p alone.
Shared rules still select every recorded reader of that file. A print change in the verifier
invalidated only step 10 across all 32 saved release records. This last result is a dependency
test. The two consecutive package bakes required above are still outstanding, as are warm
land and world assembly. Evidence in storage/bake-split/queue-restart/progress.md and
storage/jobs/queue-solve-edits.log, queue-solve-scope.log and queue-verify-scope.log.

## Land and World exports, 2026-12-15

Integrated the static sides and mounted props (PERF.108) and prop placement and approach lists
(PERF.36) on the queue branch. A fresh Land calculation took 766.2 s, World 338.5 s. Changing
the layout and room-fact producers to record fields reran 3l and 3r once. Their 32,051 and
60,114 computed outputs changed no pieces and Land stayed done.

Undoing the burial mound move changed the placement of one portal member and the finish of
one closed edge. Land took 8.5 s and World 5.0 s inside the steps. Both pairs of edge files
matched the archived pre-edit release. Step 6e checked one list with no queries, 6c skipped.
Step 6w still prepared 61,544 pieces to change two. It decided ways for 58 rooms and took
61 s including checks. Further queue work is needed here and on the tail of the bake.

On reapplying the edit, all 50 Land and 46 World outputs matched the same-code full
reference by SHA-256. Land took 9.4 s and World 5.1 s inside the steps (12 s and 7 s
including checks). The whole isolated run through World took 95 s, including 58 s for 6w.
Only the two retained-state read lists changed in the Land store, and only the exported
edge table changed in the World store. A later release still needs its own verification.

## Unchanged replay on 2026-12-15

Package `perf791215` landed at `1e50eba852`. The cold run started at store sequence 1 and took 3,725 seconds including a 176-second push. Job `warmcheck-perf791215` started at sequence 259 in the same store and took 28 seconds for the release steps. It reused all 32 steps through verification, including the verification stamp. Only placement ran, into a separate directory. The two manifests matched byte for byte.

Times in seconds come from `<storage>/packages/perf791215/land.log` and `<storage>/jobs/warmcheck-perf791215.log`. Each step is rounded independently.

| Step | Work | Cold | Replay |
|---|---|---:|---:|
| 1m | Area masks | 1 | 0 |
| 1r | Relief | 1 | 0 |
| 2 | Facts | 10 | 1 |
| 2p | People | 4 | 0 |
| props | Props | 23 | 0 |
| 3l | Room layout | 54 | 1 |
| 1t | Terrain | 2 | 0 |
| 3 | Edges | 98 | 1 |
| 3r | Rooms | 43 | 0 |
| 5 | Land | 1032 | 3 |
| 6e | Land edges | 34 | 0 |
| 6c | Cave frames | 20 | 1 |
| 6w | Way ends | 110 | 1 |
| 7 | World | 349 | 2 |
| 7p | Paint | 34 | 0 |
| 7v | Gem gates | 1 | 0 |
| 7c | Cover | 53 | 1 |
| 7s | Side pieces | 106 | 1 |
| 7k | Cave shell | 288 | 1 |
| 8s | Ground ways | 76 | 1 |
| 8w | Way records | 7 | 0 |
| 8 | Found land | 88 | 1 |
| 8o | Ground owners | 7 | 0 |
| 8i | Land inputs | 18 | 0 |
| 8x | Layout binary | 10 | 1 |
| 8g | Far rasters | 6 | 0 |
| 8f | Far levels | 528 | 1 |
| 8t | Room tiles | 412 | 1 |
| 8tp | Tile pack | 54 | 0 |
| 8te | Tile export | 2 | 0 |
| 9 | Manifest | 4 | 1 |
| 10 | Verify | 56 | 0 |
| 11 | Placement | 2 | 1 |
| 12 | Store push | 176 | Skipped |

## Verifier-only edit on 2026-12-15

Job `bake-test-verify-code` used an isolated copy of the `perf791215` replay folder and its store at sequence 259.
All 32 receipts were valid before the edit. Changing only a print call in `bake/tools/verify.py` invalidated step 10 alone.
The runner skipped the other 31 steps and finished in 70.4 seconds, including 66.8 seconds for verification and 0.6 seconds
for its checks. Only receipt 10 changed. The verification stamp changed only in `verifier_key` and `verified`.
All 32 receipts were valid on the next check.

Job `bake-code-outputs` confirmed that all 80 output hashes matched the cold bake and the manifest verified.
Both jobs exited 0. See `<storage>/bake-split/queue-restart/evidence.md`. This measures step reuse.
The change queue requirement above also calls for measuring work inside steps when inputs change.

## Changed inputs and local exports, 2026-12-15

The private replay starts with the same 32 steps and the same map. Test costs for the first run after changing
calculation files separately from costs for editing a room. Stop before a local edit launches an unexpected global pass.

- Reading files now register their keys, versions and ordered row digests. The map contributes membership changes.
  A local name change used to open every reading file. The rename, undo, add, undo, delete, undo and replay test
  opened 0, 0, 1, 0, 0, 1 and 0 files respectively. All input kinds matched separate fresh stores at every point.
  The one-reading edit and undo matched 68,433 facts. Preserve verdict order when evidence is tied.
- Props retain each room's word answer, area, city, landmark dependencies and contribution to the report. An observer
  wakes when the room beyond its exit loses or gains the landmark. Removing and restoring a well woke those two
  rooms and restored the report. The initial full-map conversion preserved all 60,115 public prop pieces.
- Layout checks the old and new geometry of a pinned portal. The family label excluded otherwise eligible towers
  and houses. Keep the checks on stair, river, floor, frame and fit. Retain the stair export for local edits.
  The first full layout wrote one new piece. Loading a changed portal for export updates the affected binary rows.
- The gate reader indexes sides by room. Way seating reads the affected ends and linked shell seats. The land step
  keeps unfit openings in the index so untouched rooms still count toward the ceiling. The static producer reads
  seat kind names independently of the calculation. The command that runs verification delegates to the checks.
- Initial calculation changes on the private baseline ran Land in 485 seconds with 196 tiles and 96 joins reused
  and no change to 17 surface files. The first way calculation took 89 seconds and preserved 45,678 pieces.
  These costs include replay and assembly. They are not single-edit times.

Evidence includes jobs `queue-ingest-members`, `queue-reading-one`, `queue-reading-clean`, `queue-base-layout`,
`queue-props-near`, `queue-base-land2`, `queue-base-wayworld`, `queue-way-lazy2` and `queue-portal-rows`.
The broader criterion remains open for raw map changes, multi-room edits and changes to shared calculation code.

## Portal comparison and code boundaries, 2026-12-15

The isolated move of room 101424 in Anton's Green Tower exposed two missing inputs. Reconstruct the previously
accepted model and rule entry when checking the frame. Recompute the building plan for the frame too. Moving the
top floor breaks its overlap with the floor below. The full layout split the house into two, while the first
local calculation kept three rooms together. The corrected calculation matched the three full layout records.
Undo woke three calls and submitted three pieces. Check other rooms and the return to the original files before
accepting the sequence. A changed house model, edge table or nonlocal room fact still blocks the shortcut.

The tile producer previously included the previous room producer's execution trace in both input keys. Running a
different code path for one room changed that trace. The queue now carries the actual encoded rows and room facts.
An unexplained encoded row forces a global pass. The private test checked the old signature against the original
producer and recorded inputs before converting its signature without moving the cursor. On that first move the
producer visited three rooms, retained two prop plans, made one family and repacked one tile. A normal first run
with the old signature can take a full pass. Do not count this isolated result as a full bake comparison.

The seating calculation is separate from the shared record reader. Verification now uses the same recorded code
as the step store. A diagnostic edit should leave the verdicts reusable. The fact registry and count-band check
point at the calculation. Jobs queue-geometry-diff, queue-geometry-house, queue-tower-return, queue-tile-proof,
queue-tower-tiles, queue-rows-tower, queue-isolation-test and queue-scope-tests cover these changes. The last two
passed 202 and 281 tests respectively, with overlapping coverage.

## Edges after a house split, 2026-12-15

The complete layout for room 101424 matched 32,052 pieces. The room's four closed walls changed their tint.
A different wall family or geometry still requires the solver. Room tint fields and the near wall tint now travel
with the local finishes. An unmodelled house can split without changing the model table. This requires a fixed
portal with no model or inside record for any member before or after and unchanged unplaced exits.

On the first undo the edge step requested 30,179 saved pieces for four rooms. Changing a fact link loaded the
entire reads and facts tables to remove unreachable facts. Follow only the previous and current dependencies
of the affected readers. Keep dependencies used by another reader outside this set, including indirect readers.
The test removes a cycle and preserves the two facts still used from outside, with whole-table loads forbidden.

Jobs queue-split-tower, queue-tower-edges and queue-split-complete measured the move with a pause for the tint
and summary fix. Land 11.86 s, World 9.03 s, ways and seating three rooms apiece. Paint, cover and cave shell
kept. Sides computed one frame and three storeys, but took 76.6 s including assembly. Tile production made one
family and the packer rebuilt one tile. Verification reused 22 checks and ran four. Both layout files matched
a whole export, 13 of 80 outputs changed and the manifest verified. The undo restored all 80 outputs. The
subsequent receipt check noticed the new edge code being tested. Do not treat this split run as a single timing.

Job queue-source-probes checked seven isolated source edits. Seating, side frames, tile packing, gates and
verification logging affected only 8s, 7s, 8tp, 7v and 10 respectively. The driver affected 9. The prop queue
affected props and 9. In queue-source-runs the logging edit reused all 26 verdicts in 5.6 seconds. The gate rule
checked 13 sides. The prop counting rule ran all 30,058 calls and changed no outputs. Undo restored all 80 files
and all 32 step receipts were reusable. Aggregate prop reporting still shares the room calculation's code scope.

## Two complete private edit round trips, 2026-12-15

The test worktree used e9d819d698 and the private perf791215 copy. Checks included a guard before expensive steps,
through verification, with no placement or publication. The 32-step times include guards and exclude ingestion and
the independent comparisons. They measure warm changes with the migrated signatures. Load on Arch varied.

| Single local edit | Forward | Undo | Layout calls | Edge rooms | Way rooms at each stage | Prop plans checked | Static families made | Tiles packed |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 101424, tower top east one cell | 171 s | 151 s | 3 | 4 | 3 | 1 | 1 | 1 |
| 3980, mound top east one cell | 225 s | 244 s | 56 | 59 | 58 | 1 | 5 | 2 |

The tower edge step requested 699 saved pieces in both directions. All 343,254 edge records matched a whole
calculation. For each edit, 32,052 layout pieces matched a full calculation and both binary layout files matched
a full export. Each edit changed 13 of the 80 shipped files. Each undo restored all 80 hashes, the manifest
verified and the affected layout, edge, room, way, seating and static records matched the saved reference. All
32 steps were reusable. Sides took 49 and 63 seconds, including the combined file.

Separate input checks removed a well and changed a reading, with an undo after each. The well woke one prop call.
The reading woke one fact call and skipped props. The public prop records matched all 60,115 independent results
on edit and undo. All 68,433 facts matched on both runs. These are isolated input comparisons.

Jobs queue-tower-final, queue-tower-final-return, queue-mound, queue-mound-return, queue-edge-oracle,
queue-extra-inputs and queue-extra-check. The first well comparison used an unset test path. The second job
resumed that comparison with the actual private map. Timings and source probes are in
`<storage>/bake-split/queue-restart/conversion/evidence.md`. These tests do not establish local scope for a
terrain change, a raw map block edit or a move that changes frame membership.

## Remaining verification on 2026-12-16

The 28 s unchanged replay and verifier-only check above cover perf791215. The subsequent queue791215a release at 26c9609cd4 resumed from 6w and verified successfully. That tests restart, not an unchanged run of the integrated queue. After the bake pause, compare the integrated cold and unchanged receipts including Land and World, and inspect declared-read warnings in both attempts. See board handover fdd11f9d8bde and <storage>/bake-split/queue-restart/conversion/evidence.md.

2026-12-17 audit: still open; its own "Remaining verification on 2026-12-16" section lists the integrated cold vs unchanged comparison as not yet done.

## Carried over from FEAT.163 (2026-12-21)

The user, 2026-10-29: "could we only rebake the area that changed AND the input that changed? Or from that input on. And then analyse, which things like never change and which (user edited positions) change often?" Acceptance to add: a one-room hand edit recomputes only the pieces its area reaches; the count is recorded.

## Carried over from FEAT.223 (2026-12-21)

The user, 2026-11-09: "work in parallel on the bake performance improvements ... for small changes only the small area is rebuilt". Target: a one-room edit release in about 6-8 min (floor about 4-5 min). FEAT.311 (fast place-to-bake cycle) is the longer-term home.

## Refresh 2026-12-22

Unchanged inputs in a release: package win1300-1220 ran the steps 2, 3, 5, 6e, 6w, 7, 8t, 8te and 8f in 0 to 1 s each (<storage>/packages/win1300-1220/land.log). That answers the title. Left: the one-room edit against a clean bake, and what new planes code costs (PERF.77, whole-map passes).

## Audit 2026-12-30

The title is met: an unchanged resume of package wide1230 (attempt 5) replayed every step in 52 s. Not met is the target carried over from FEAT.163 and FEAT.223, that a one-room hand edit costs about 6 to 8 minutes: attempt 8 took 1200 s after a hand layout change. BAKE.241 cuts step 5 for a changed land_hand.json line; the whole-map passes of 3l, 5h, 7s and 8 remain.

## Closing reason 2026-12-31

Met: an unchanged bake replayed in 52 s (wide1230, attempt 5, 30 December). The wish for a one-room edit (the user: "could we only rebake the area that changed AND the input that changed?") goes on in BAKE.115 and BAKE.241.

## Closed by the user, 2026-12-31

> YES

Source: session Performance tickets, answer to: may I close the 20 finished bake tickets?. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
