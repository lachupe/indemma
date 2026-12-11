---
id: "FIX.p-the-cave-shell-reads-the-way-records-it"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.p-the-cave-shell-reads-the-way-records-it — The cave shell reads the way records it rewrote: a rerun of the step alone drifts
## Goal and scope

The cave shell step (`bake/cave_shell/step.py`) reads the way records beside its edge table (`OUT/ways.json.gz`, `rooms.way_records()`) and
writes its seated spots, window widths and crossings back into that same file. Run twice on one folder, the second run takes the first
run's output as its input: its tasks miss the store and it writes another `cave_shell.bin`. The release is not hit today, because
`way_records.take_in()` (world_bake's vertical_ways part, before the shell) rewrites `OUT/ways.json.gz` from the way bake's file every run;
`take_in()` itself reads the folder's own records when it is given none (a trial). The user: "Steps start clean from clean inputs";
"Every step is SINGLE, every step is RESUMABLE".

Wanted: the shell's way records come from the way bake's file as taken in (the given records plus `ring_gates()`, a pure function of
them), never from a file the shell or take_in has written; the shell writes `OUT/ways.json.gz` from them. One reader of the taken records
(`bake/ways/way_records.py`), called by take_in and by the shell.

Owned paths: `bake/ways/way_records.py` (take_in), `bake/cave_shell/rooms.py` and `step.py` (the records' source), `tools/world_bake.py`
(hands the given records to the shell).

Fact and owner: none new; the shell stays the one writer of the seated spots (FIX.795).

## Acceptance

- The cave shell step run twice on one folder reads every task back the second time and writes the same `cave_shell.bin`.
- The world step's record (bake/shared/step_record.py) lists no `rewritten` read for the way records.

## Validation

A rule test: two runs of the step on one folder, the same bytes and every task read back. The cave shell Python tests.

## Decisions and evidence

PERF.78 worker, 2026-12-11 (`<storage>/bake-model/switch/speed/PERF78.md` section 5): on a scratch copy of keep-bake-pkg23, a rerun of
the step on its own folder without putting `inputs/ways.json.gz` back read 1,093 of 3,113 tasks back, baked 2,020 (560 s at 4
workers) and wrote 9,963,072 triangles against 9,962,081 (another sha). With the records put back first: 3,113 read back, the same sha.

## Handoff / resume

Updated: 2026-12-11
Commit: none
Implemented: nothing
Validation: none
Next action: one reader of the taken records in way_records.py; the shell reads them from the given file
Blockers / unverified: none
