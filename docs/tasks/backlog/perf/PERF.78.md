---
id: "PERF.78"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
landed: "e794013a0ab9 2026-12-11"
closed: "2026-12-16"
---

# PERF.78 — Cave shell: tasks read back from the piece store, and the largest tasks split
## Goal and scope

The cave shell took 308 s of release stage 2 (801 s): 6 workers, 3,113 tasks baked and 0 read back from the store, the slowest
single task 136 s (`rooms` of space:goblin-town). Two things are wrong: a shell whose inputs did not change is baked again
instead of read back, and one town's task sets the floor of the step whatever the worker count.

Wanted: every cave shell task keyed by the pieces it reads and read back from the piece store when they are unchanged; the
largest tasks split (by storey part or tile) so no single task is longer than a stated bound; the worker count taken from
BAKE_WORKERS like the other steps, within what memory allows.

Owned paths: `bake/cave_shell/`.

Fact and owner: none new; the cave shell step stays the one writer of `cave_shell.bin`.

## Acceptance

- A second bake with unchanged cave inputs reads every task back; the step log says how many were read and how many baked.
- No single task takes longer than 30 s on the test machine, or the reason is written here.
- `cave_shell.bin` is byte-identical between a cold bake and a replay.

## Validation

The Python tests of `bake/cave_shell`; one cold and one warm release bake; timings warn, never fail.

## Decisions and evidence

Evidence: the release bake of package huntbake, 2026-12-09 on the test machine (12 cores, 30 GB): step logs `<storage>/bake-logs/20261209-182545-world` (first run, 48 min) and `<storage>/bake-logs/20261209-192609-world` (the resume, inputs unchanged). Stage 2 log: "6 workers, 308 s, slowest task 136 s ('rooms', 'space:goblin-town', 0); 0 tasks read back from the store, 3113 baked".

## Handoff / resume

Updated: 2026-12-11
Commit: perf/78-cave-shell
Implemented: Slice 1 below (cause found, rooms and openings split, BAKE_WORKERS)
Validation: scratch replay cold and warm, byte-identical; cave shell store and split tests
Next action: the cold and the warm release bake at landing
Blockers / unverified: none

Slice 1 (perf/78-cave-shell, 2026-12-11, PERF.78 worker):
- Why 0 of 3,113 were read back: main's task store keyed every task by the whole import graph of `bake.cave_shell.step`, so any
  landing or resume that touched one file of it re-keyed all of them (the PERF.79 class). PERF.91 (this branch's base) keys a task by
  the code it ran; the task keys are otherwise stable (same bytes across hash seeds). Evidence: `<storage>/bake-model/switch/speed/PERF78.md`.
- Before, the base code on a scratch copy of keep-bake-pkg23 at 4 workers: warm 3,113 read back, 0 baked, 18 s. A partial rebake of
  2,020 tasks took 560 s, the slowest 149 s (`rooms`, goblin-town, 0); the release of 2026-12-09 logged 6 workers, 308 s, the slowest
  136 s.
- Change: a storey's rooms are baked 12 rooms a task (`rooms_part()`) and its formations apart (`grown_task()`), joined in the
  rooms' order. A storey's openings (halls, doors' clearance, plain windows) are a task of their own. The pool takes BAKE_WORKERS,
  lowered by free memory. The summary line counts the tasks over 30 s.
- After, same replay at 4 workers: cold 558 s with 4,883 tasks, the slowest 130 s (`tiles`, goblin-town, 0). Warm: 4,883 read back,
  0 baked, 27 s. cave_shell.bin is byte-identical to the base code's (sha 13aed4a6), cold and warm.
- Over 30 s, with the reason: a storey's `tiles` task (mesh.build(), one storey's mesh; goblin-town 0 at 130 s) stays whole. Its cost
  is the distance field at every grid point, and each point reads every room and way of the storey. Splitting it by tile means either
  handing a whole-storey outline between tasks or limiting the field to the rooms near a tile. A limited field changes the bytes
  (`smin()` of a far shape is not exactly the near value in floating point), so it was not done ("with the result unchanged").
  Goblin-town's hidden-way tasks (`secret`) take 20-36 s each under load: one patch each, so they cannot be split further.
- Found on the way: a rerun of the step on its own folder reads the way records it rewrote, misses 2,020 tasks and writes another
  file: FIX.1068.
- Left for the landing: the cold and the warm release bake (the step's line gives read back, baked and the tasks over 30 s).

Slice 2 (perf/78-cave-shell, 2026-12-11, PERF.78 worker): FIX.1068 here, at the Coordinator's word: the shell's way records are made
again at every run from the given records (taken(), the one reader take_in uses too) and the side stage's kept answers
(way_walls.json), never read back from the ways.json.gz it rewrites; world_bake hands --ways to the shell. Rule test: the step run twice
on one folder writes the same bytes and reads every task back (red before: a-dark-tunnel-2's second run baked 12 of 12 again and wrote
other bytes).

## Closure on 2026-12-16

The landed shell split and corrected way inputs (e794013a0ab9) passed test_cave_shell_store and test_cave_shell_rerun against b6427c749a. Cold and warm files matched and every task was reused with zero baked on replay. The same-folder case passed separately with the shipped way records. The test harness warned about unclosed readers. The recorded full comparison above reused all 4,883 tasks and explains the slow whole-storey meshes. The December 15 perf791215 cold and warm release pair verified the manifest. The warm release reused the entire step, so the task counts come from the direct comparison. The later queue791215a step 7k log still reports slow tiles and openings. The timing exception remains relevant for the whole-storey distance field and individual hidden patches.
