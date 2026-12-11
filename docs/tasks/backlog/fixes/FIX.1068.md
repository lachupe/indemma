---
id: "FIX.1068"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "e794013a0ab9 2026-12-11"
stage: "shots"
stage_note: "landed 2026-12-11; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1068 — The cave shell reads the way records it rewrote: a rerun of the step alone drifts
## Goal and scope

The cave shell step (`bake/cave_shell/step.py`) reads the way records beside its edge table (`OUT/ways.json.gz`, `rooms.way_records()`) and
writes its seated spots, window widths and crossings back into that same file. Run twice on one folder, the second run takes the first
run's output as its input: its tasks miss the store and it writes another `cave_shell.bin`. The release is not hit today, because
`way_records.take_in()` (world_bake's vertical_ways part, before the shell) rewrites `OUT/ways.json.gz` from the way bake's file every run;
`take_in()` itself reads the folder's own records when it is given none (a trial). The user: "Steps start clean from clean inputs";
"Every step is SINGLE, every step is RESUMABLE".

Wanted: the shell's way records are made again at every run from the inputs the stages before it read or kept: the way bake's file
as taken in (the given records plus `ring_gates()`) and the side stage's face-wall answers. They never come from a file the shell or take_in
wrote. The shell writes `OUT/ways.json.gz` from them. One reader of the taken records (`bake/ways/way_records.py taken()`), called by
take_in and by the shell (`shell_input()`).

Owned paths: `bake/ways/way_records.py` (take_in, stamp_walls), `bake/cave_shell/rooms.py` and `step.py` (the records' source), `bake/shared/manifest.py` (way_walls.json), `tools/world_bake.py`
(hands the given records to the shell).

Fact and owner: none new; the shell stays the one writer of the seated spots (FIX.795).

## Acceptance

- The cave shell step run twice on one folder reads every task back the second time and writes the same `cave_shell.bin`.
- The world step's record (bake/shared/step_record.py) lists no `rewritten` read for the way records.

## Validation

A rule test: two runs of the step on one folder, the same bytes and every task read back. The cave shell Python tests.

## Decisions and evidence

The ticket first named the taken records alone; the side stage's face walls (`set_walls()`: window depth, a yard gate's height, a
leaf's opening) are also read by the shell (framed_windows(), the necks), so its answers are kept and applied again.

PERF.78 worker, 2026-12-11 (`<storage>/bake-model/switch/speed/PERF78.md` section 5): on a scratch copy of keep-bake-pkg23, a rerun of
the step on its own folder without putting `inputs/ways.json.gz` back read 1,093 of 3,113 tasks back, baked 2,020 (560 s at 4
workers) and wrote 9,963,072 triangles against 9,962,081 (another sha). With the records put back first: 3,113 read back, the same sha.

## Handoff / resume

Updated: 2026-12-11
Commit: perf/78-cave-shell
Implemented: `way_records.source()` and `taken()` (given, else data/world's; plain(), ring_gates()), take_in() on them and never on the
folder's own file. stamp_walls() keeps the side stage's answers as `OUT/way_walls.json` (a bake output, manifest OUTPUTS) beside
stamping them. `shell_input()` = taken() walled() with those answers. The cave shell step takes `--ways GIVEN` (world_bake hands
`args.ways` through `in_bake()`) and reads its records through `rooms.records_source((given, out))`; the tools that read a finished
folder keep the file beside the edge table.
Validation: tests/test_cave_shell_rerun.py `test_a_second_run_on_its_own_folder_reads_every_task_back_and_writes_the_same_bytes`
(dark-cave and a-dark-tunnel-2; red on the code before, where a-dark-tunnel-2's second run wrote other bytes).
Next action: the landing's cold and warm release bakes
Blockers / unverified: none

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (e794013a0a 2026-12-11 FIX.1068: the cave shell makes its way records again from the given fi); not re-verified by picture.
