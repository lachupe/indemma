---
id: "FEAT.207"
kind: "feature"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
stage: "gate"
branch: "perf/bake-reach-1203"
---

# FEAT.207 — The land bake re-bakes only what an edit reaches: a hand edit's impact assessed per place, not the whole map
## Goal and scope

The user, 2026-11-07: "Impact needs to be adaptively assessed. One room added somewhere on the edge does not change entire
map. One change in height possibly affects some rooms around, but it should not affect the whole map."

Today bake/stale.py and the release's incremental start (FEAT.163) work per stage: any change to a hand layer
(heights_hand.json, layout_hand.json, land_hand.json, found.json) makes stage 1, the land of the whole map, start `full`
(772 s in the second landing of 2026-11-07, 638 s quiet), and every landing package carries map edits. Stage 2 then also ran
`full` because the package bakes ran in fresh worktrees (outputs missing: corridors.bin, sides.json, ...).

Wanted: a changed hand entry is held against the kept bake by WHAT it reaches: the rooms it names, their neighbours within
the reach of the solve (ring, slope, the hand statements that name them), the tiles under them. Only those tiles/regions are
solved again on the kept land; the rest keeps its kept output. A change whose reach cannot be bounded (a knob, the code,
the map) stays `full`. Owned paths: bake/stale.py, bake/manifest.py, bake/release.sh, the land solve (bake/room_heights.py,
bake/coarse_bodies.py, bake/hill_country.py), tools/world_bake.py --from-stage.

## Acceptance

- One hand height or one room line changed: the land stage solves only the tiles it reaches, in well under a minute on arch.
- The result equals a full bake's within the verify's tolerances (the hand statements, bridges, ways) on the touched area;
  outside it, byte-equal to the kept bake.
- stale.py says the reach it planned (rooms, tiles) in one line, so a landing log shows why it baked what it baked.

## Validation

A kept release, one hand edit, the incremental bake against a full bake of the same tree: the verify holds on both, the
diff is confined to the reported tiles. tests/test_stale*.py for the reach computation.

## Decisions and evidence

- Logs: arch:~/mume/storage-notes/second-1107/release.log and pkg3-1107/release.log ("stage 1 starts: full (stale from read:
  ... data/overlays/heights_hand.json; data/overlays/layout_hand.json ...)").
- Related: land.sh decides now whether a landing needs a bake at all (fix/packages-first, 2026-11-07); this ticket makes the
  bake it needs small. P1.8 (land shapes) owns the land solve.

- 2026-11-09, the user (via the coordinator, answering FEAT.217's plan): a hand door edit re-bakes the touched doors at once,
  so the editor shows the baked look. That needs step 3 (the quick re-bake), which the user now wants for door edits. Scheduled
  right after FEAT.217 lands, as a bake job for P2.2.

## 3d: door re-bake (2026-11-09, branch feat/207-door-rebake)

The user's answer (FEAT.217's plan §7a): a hand door edit in the map editor re-bakes the touched doors at once, so the editor shows
the baked look and never a client guess. This is the one slice of step 3 built first; 3a-3c (land windows) stay parked.

Built:
- Rooms mode of the edge bake: `bake/steps/bake_edges.gd -- --map=M --rooms=ID,ID --out=PATCH.json [--overlay=FILE] [--base=EDGES.gz]`
  builds the door and edge records of the faces touching those rooms only (`EdgeTable.patch()`, the same EdgeWays/EdgeTable/KitFace
  code as the full bake; `EdgeTable.touched_faces()`: the rooms' four sides, the room across each, rooms beside on a wide side).
  The patch: `{schema, base, rooms, faces, doors, edges}`; `base` is the sha256 of the kept edges.json.gz (`EdgeTable.base_of()`).
  `--overlay` lays the user's edited overlay over the shipped layers (`BakeLoad.load(..., edited_overlay)`).
- `tools/door_rebake.sh --rooms=... [--map] [--overlay] [--out] [--base] [--dry-run]` runs it through `tools/godot_slot.sh` into
  `user://door_patch.json` (the machine's local layer, `EdgeWays.PATCH_PATH`; never data/world).
- The client layer: `EdgeWays.use_baked()` reads the patch if present; `EdgeWays.lay_patch()` lays it (patched faces win in `door()`,
  its edge records replace the baked ones); a patch whose base is not the loaded edges file is ignored with a log line.
- The editor hook: `DoorRebake` (src/runtime/features/edit/door_rebake.gd), owned by `OverlayDocument`: on a save it names the rooms
  whose door_looks, door_leaves, door_sizes or wall_kit changed since the last load/save, starts the tool with `OS.create_process`
  (background), polls each frame, then lays the patch and `MapWindow.rebuild_rooms()` for those rooms. No checkout (exported build):
  a status line and nothing else.
- Tests: tests/door_rebake_smoke.gd (fast), tests/test_door_rebake_sh.py.

Waits for P2.2:
- The sides refit: a TODO hook at the end of tools/door_rebake.sh for `python3 bake/side_compose.py refit --sides=KEPT --doors=PATCH.json
  --edges=K1,K2 --out=OUT.json` (skipped with a note while the entry does not exist), and the client reading its output.
- FEAT.217's DoorLook: today's door record is what is re-baked; when DoorLook lands in EdgeWays._door, the same path re-bakes the full look.
- While the patch is on its way the editor's live overlay still makes the old client-side guess for the saved door (the live
  `_door` path exists until FEAT.217's client half deletes it); the patch then replaces it.

## Handoff / resume

Updated: 2026-11-09 CET
Commit: step 3d (hand door edits re-bake at once) landed on main e76838d97; step 2 feat/207-reach; step 1's findings fix/p18-land-time 910e6dd76, fix/r2-ledge-holds-off
Implemented: step 1 (measured) and step 2 (the reach by content). Step 3 is designed, NOT approved: the coordinator puts it to the user.

Step 1, stage 1 of a release (arch, release-keep 041722 before the hills against 044608 with them; two story passes, then the real pass):
solve 12 -> 16 s a pass (story sweeps 9.5k -> 14.1k); the areas' land misty-block 5,960 -> 19,373 cells (14 -> 26 s), the Redhorn
1,389 -> 4,338 (15 -> 28 s) a pass; fine stamp 61 -> 75 s (story passes), stamp + surface 169 -> 182 s (surface flat at 92 s); planes flat
at about 152 s. The cause, the hill holds (landform_hold): their late moves seeded the areas' land (fixed in fix/p18-land-time) and
the lifts compounded (775 rooms over 3 units, up to 35), so the holds are off (fix/r2-ledge-holds-off). With them off stage 1 is back to
about 464 s. Where a pass goes: solve 12-16 s, areas' land about 30 s, stamp 60-75 s; real pass also surface 92 s, planes 152 s.

Step 2: bake/reach.py, `python3 bake/stale.py reach WORLD --keep K --state S NAME=PATH... [--json]`: the rooms (and cell rects of
position-only entries) a change since the kept release reaches, read room by room from the hand layers (by id/key), found.json's
`bake` section, and the kept copies of settle, census and edges; code, knobs, map, arda, readings and anything it cannot place are
`unbounded`. A pure content diff: no rings, no solve. tests/test_stale_reach.py. Open: layout_hand `fp:` fingerprint keys need
mapping to bake rooms; found.json's `layers` stamp is skipped on the assumption the layout diff covers it.

Step 3 design (the step-1 judgement): do NOT window the height solve (12-18 s a pass, global by nature: readings orders, unions, water
reaches, areas re-solved whole, Gauss-Seidel carrying a change along a sweep; a window is faithful only with a growing boundary check
and saves little). Run the solve in full each pass; the rooms whose floor moved >= 1 mm against the kept bake (bake/touched.py already
measures this) plus reach.py's rooms and rects are the touched set. Then (a) re-run only the knowledge areas whose region the touched
set meets (the areas' land, tools/world_bake.py land_stage) over the kept coarse land; (b) re-stamp only the touched rooms' rects over
the kept stamp state (bake/surface_resume.py keeps it; fine_stage.fine_stamp() needs a window mode); (c) touched.json from (a)+(b) for
the existing surface and planes tile replay (bake/tile_keep.py, --touched). release.sh: when reach is bounded, stage 1 takes this path
instead of `full`; stale.py says the reach in one line. Expected for one hand edit: about 3 x 15 s solve + small land/stamp windows +
touched tiles = 1-2 minutes, not "well under a minute" (that would need the story passes' shifts reused). Faithful by construction
within the verify's tolerances; byte-equal outside the touched tiles. Validation as in the ticket (one hand height, one layout room
line; incremental against full on the same tree, between packages, the exclusive lane).


### Slice 2026-12-03 (branch perf/bake-reach-1203, ADR 0239): measured, and two parts that were baked for nothing

The user, 2026-12-03: "It feels like whatever we do, bake takes like an hour". Measured on the kept releases of that day (their step logs).

Stage 7 (stage 2), 743 s quiet / 875 s busy: fine_field 100-137 (stamp 14, surface 65-83: all 283 tiles solved again; coarse bodies 6, side
plan 14), write 20, planes 207 (join 100-113 on one core: mouth_land 30, settle_courses 27, decks 15; tiles 49-52: 44 of 62 solved again for 54
notches; room planes 18-20), paint 24, ways 3, cover 11, side pieces with the cave shell 322-340. The "untimed 7 minutes" are that last part:
it is clocked on the stage's closing line, which a failed run never prints. Inside it (a copy of the world, busy machine): the land's pass
`side_pieces.run()` 167 s on one core, its verify 35 s, the frames 78 s, and the cave shell 150-260 s of wall time, about 1,700 task seconds
(hidden ways 745, tiles 470, rooms 275 of which Goblin-town's one task 135-227 s, plans 155, prep 55).
Stage 5 (stage 1), 690-774 s: two story passes 195 (solve 35 each, fine_field 42-68, the mountains a cache miss in each), the real pass 228
(solve + land 44, stamp 34, surface 99, side plan 14, write 9), planes 289 (all 62 tiles 97, join 130, room planes 19).
Stage 4, edges: 192-204 s, one Godot thread.

Built:
- F1, stage 2 reads stage 1's surface back again. FEAT.107's resume missed in every release (`surface: no state kept ...: value ridges`): the
  coarse bodies read the desolation record from OUT/cover.json, stage 1's OUT (the keep folder's land) never has one and stage 2's (data/world)
  holds the release before's: 1255 against 1245 land records, other ridges, another key. Stage 1's real pass now names stage 2's folder
  (`world_bake.py --desolation-of`, `recipe.py` `world`, release.sh); the story passes plan as before. The plans' call cache names the record's
  file. Changed on purpose: stage 1's land now has stage 2's ridges, so the ledges and the way records are planned on the land stage 2 notches.
  Proof on copies of the kept release (stage 2's fine_field and write, from the kept land snapshot): solved again against stage 1 with
  the record then stage 2 reading back: every file the same bytes but the `timing` seconds in surface.json and world.json (and the gzip
  header of room_land.json.gz, its content the same); the fine stage 148-185 s solved, 23 s read back on a busy machine (a release: about
  115 s to 20 s).
- F2, the cave shell's tasks kept (`bake/call_cache.py` TaskStore, `bake/cave_shell/step.py`): each storey's plan, tiles, rooms and hidden-way
  task by the step's code, the files its modules read when imported, its arguments' bytes and the files it opened. Proof on a copy of the
  world: cold 227 s, warm 23 s (3057 tasks read back, 0 baked), cave_shell.bin, play_zones_cave.json and the way records the same bytes as
  main's in both. The store: about 74 MB a generation, 1 GB kept.

Not built, ranked by what a release would save (each needs its own slice):
1. The desolation record made before the coarse bodies in the same bake (today both stages read the bake before's cover.json: the land depends
   on what the last bake left in the folder). Changes bytes (cover.json holds 19,067 of the 20,597 records `desolation.run()` makes): a design call.
2. The cave shell's key is the step's whole import graph (201 files: any bake code edit bakes every cave again). Cut the imports of
   bake/cave_shell down to what it runs; and split rooms_task by rooms (one task is the cold bake's whole wall time).
3. `side_pieces.run()`, 167 s on one core, and its verify 35 s: per side with shared tables; a store by side needs the tables it reads named first.
4. The planes' join, 100-130 s on one core in BOTH stages: stage 2 differs from stage 1 only at 54 notches (526 points). A window of the join
   about the notches, or the notch laid after stage 1's planes with no second planes stage (changes bytes: a design call), saves up to 200 s.
5. The story passes, 195 s: their cache's key is the code of 103 files, so a side-pieces edit runs them again. Narrow the key to what the passes run.
6. Stage 2's tiles: 44 of 62 solved again for 54 notches (10 cells about each, tiles of 35 cells): smaller tiles or a tighter reach.
7. Edges, 192 s in one Godot thread: the rooms mode (3d above) run in shards and merged.
8. Call cache across stages: the coarse bodies and the side plan (20 s) never hit in stage 2, their keys hold OUT's land files by path.

### Slice b, 2026-12-03 (branch perf/bake-reach-1203b, on perf/bake-reach-1203)

The user, 2026-12-03: "Fable runner was supposed to work on parallel processing and on doingonly what changed". Asked: the join in parallel, a
window about the notches in stage 2, a store for the side pieces, the edges in shards. One built; the state of the others, so that the next
slice starts where this stopped:

Built: the cave shell bakes in its own process WHILE the side pieces are laid (`cave_shell.start()` / `in_bake(..., started)` / `stop()`,
world_bake.planes_stage). Before, the one-core side pass (150-210 s) ran first and the shell (190-250 s cold) after it. Proof on two copies of
a world, the way records taken in fresh as the bake does: in turn against side by side, every file the same bytes (ways.json.gz by content:
its gzip header holds the time). Every file opened was recorded (an audit hook in both processes and their forks): the side pieces read 16
files of the folder (cover.json, cuts.bin, edges.json.gz, height_fine.bin, heights.json, landform_groups.json, mouth_seats.json,
planes_faces.json, room_land.json.gz, sea_mask.bin, side_land.json, sides.json, surface.json, water.json, water_sheet.bin, world.json) and
write frame_land.bin and side_pieces.bin; the shell reads edges.json.gz and ways.json.gz and writes cave_shell.bin, play_zones_cave.json,
play_zones.json and ways.json.gz: nothing in common. Wall time of the two together, shell cold: 200 s side by side (side pieces 200, shell
195) against their sum in turn. A release: about 130-150 s less when the shell is cold (any bake code edit), about 20 s when it is warm.
A side check that stops the bake stops the shell (it may already have written its files: the world is unverified and the next bake writes
them again).

Not built, and why (measured or read, not guessed):
- The join in parallel. It is 18 passes in a fixed order, each reading and writing the one land array (settle_courses calls the bank rule
  over the whole array; mouth_land lays its mouths one after another on the land the one before left). No pass is a map over independent
  items today. A split by region needs, pass by pass, the reach beyond which a point cannot matter, and a proof of it; that is one slice a
  pass, the largest first: mouth_land 30 s, settle_courses 27 s, decks 15 s, side_land 9 s, pits 9 s.
- The window about the notches in stage 2: the same reach proofs are its precondition (the join about 54 notches is the join's passes run on
  windows). The cheaper route to the same 200 s is the design call of the first slice: the notch laid after stage 1's planes.
- A store for side_pieces.run(): its loop shares tables across sides (the wall index, the bridges' index, the takers, counts, the sides a twin
  holds, `sides.update()` while it runs). They must be named and split into read-only and written first. Its inputs are the 16 files above.
- The edges in shards: not worth building as asked. tools/preview_bake.sh's own note says the rooms mode costs "about half the edge step" for
  a handful of rooms: about half of the 192 s is the fixed start (map, layout, EdgeWays), which every shard would pay again, with 3.5-5.6 GB a
  Godot. First profile the fixed half inside bake_edges.gd.
- The call cache across stages (20 s): entries name OUT's files by path; they would need roles (OUT, record) instead, with every file read
  under OUT mapped, or an entry of stage 1's folder would vouch for stage 2's.

Next action: the area bake (FEAT.223's jobs), the record stays open for it
bake/touched.py, bake/release.sh, tools/world_bake.py (land_stage window), bake/fine_stage.py (stamp window).
Blockers / unverified: step 3 not approved; reach.py's smoke on a real landing diff (not only HEAD~40) waits for the next package.
