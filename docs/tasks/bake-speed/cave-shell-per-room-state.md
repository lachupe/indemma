# Step 7k per room: state (2026-12-14)

Task: 7k (bake/cave_shell/step.py) redoes only the shells and zones whose own inputs changed (sound first), and finds why it ran on one worker.

## Measured

- Cold, 8 workers, private cache: 234 s. Full release cold (12 workers): 248 s; slowest tasks are tiles goblin-town (145 s), tiles moria (58 s),
  openings goblin-town (33 s) and tiles old-mine (31 s).
- Warm, nothing changed: 13 s through the launcher (4885 tasks read back, 0 baked). Of that, frame_prep is ~10.8 s (602 preps, not stored),
  sources/read_map is 6.4 s, code_ran.hit validation is 7.2 s, and floor_models is 5.8 s (it walks every map name for each frame).
- The one-room bake (bake-logs 20261214-103802-world, step7k.log) took 194 s on 1 worker: 4858 tasks read back and 27 baked. The slowest task was
  prep space:dol-guldur (20 s).

## Why one worker

- In the release, the env line (release.sh 7k) sets OMP_NUM_THREADS=1, so FORK_SAFE holds. Without it (a bare `step_record` run),
  step_record.begin() imports numpy first, FORK_SAFE goes false and the count is 1.
- In the release, the 1 came from the cave shell's own workers() rule then, (MemAvailable - GODOT_SLOT_GB 8) / WORKER_GB 1: it dropped to 1
  under ~10 GB free. Since PERF.2 the cave shell asks pool_size.workers_for() (below), which never allows more.
  The same bake's piece runner had already been capped at 7 workers by its own memory budget.
- PERF.2 (2026-12-16) folded the two budgets into one: every bake pool, the cave shell's included, asks bake/shared/pool_size.py
  workers_for(): MemAvailable less the pool's old reserve (the cave shell GODOT_SLOT_GB, the others 3 GB) and less the growth the slot
  ledger still owes (running Godots and other live pools, which write their promises there too), over the step's old charge (the
  cave shell 1 GB) or its measured peak where larger.

## Why a one-room edit costs a whole frame

- Every kept task (plan_part, tiles_task, openings_task, rooms_part, grown_task, secret_task) is keyed by place_bytes, the pickle of the
  whole frame. One room changed therefore rebakes every task of its frame.
- tiles_task builds one mesh per storey. A per-room rerun inside a frame needs the mesh split by room, which is a deep change.
- frame_prep is not stored, so all 602 preps run on every bake (Dol Guldur alone takes 20 s).

## Done (perf/cave-shell-per-room-2)

- frame_prep is a kept task, keyed by rooms.frame_inputs(): the frame's rows and the edges touching them, its rooms' entries of the run's
  tables (doors, names, wall art, forms, chambers, ceilings, envelopes, way ends and sides, the way index) held in frame_slice.Strict, which
  raises on any key outside the slice, on a walk and on len; the pilot whole; whether its shaft shows; its share of the gems' floor rows
  (made once a run, rooms.floor_rows()); the sums of LOAD_FILES (the words and folk sizes the load's readers open).
- rooms.load() = load_from(frame_inputs()); the run's sources are read once (run_sources()).
- Whole map: the bytes are identical to the old code (cave_shell.bin, play_zones_cave.json). Warm: 5487 tasks read back, 0 baked, 10 s.
- tests/test_cave_shell_per_room.py: unchanged means nothing is baked and the bytes equal a cold run; with one room of space:dark-cave moved,
  only that frame's tasks are baked and the bytes equal a run without the store on the edited table; a fresh-process prep opens no data
  file outside LOAD_FILES; Strict raises.

## Plan (steps 1 and 3 done)

1. Store frame_prep under a strict per-frame input slice. Mappings over the slice raise on any key outside it, so there is never a silent
   miss. The slice holds:
   - the frame's rows, the edges touching them, and the doors and names of its own rooms (a neighbour's name is not read);
   - masonry forms and chambers per room;
   - the frame's way-record rows;
   - `frame in open_shafts()` (today a whole-layer read of layout_hand);
   - the ceilings and envelopes entries for the frame's server ids;
   - the gem rows.

   Whole files (pilot, murals) stay whole-file keys. Build floor_models' id_of once per run, not once per frame.
2. Key the per-room tasks (rooms_part and the zone rows) by their rooms' slice instead of place_bytes. Keep the per-storey mesh tasks keyed
   by the frame until the mesh is split.
3. Add fixture tests (made-up frame): with nothing changed, nothing is redone and the bytes equal a cold run; with one room changed, only its
   tasks are redone and the bytes equal a cold run on the edited input.
4. Stay off IMPORT_READS and code_ran while perf/world-stage-reuse is open.
