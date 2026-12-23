---
id: "FIX.1446"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "FIX.1442, 1446: const table, damaged game files"
verification: {"scenario": "A game file with a damaged block after the first, or cut short, is refused with an error that names it; a good file reads as before in the same time"}
topic_plan: "self"
fast_check: "tests/compressed_file_smoke.gd"
deep_check: "tools/quick_gate.sh --landing"
review: {"reviewer": "Fresh Opus reviewer", "model": "opus", "day": "2026-12-23", "sha": "c9e9a715a46f", "verdict": "land", "check": ["compressed_file_smoke", "test_world_pack_twins.py"], "source": "storage/topics/stabilize-1223/review-1442-1446.md", "topic": {}, "recorded_by": "862c21b6-ee0a-4aad-bbcc-c475b95e7ddd"}
implementers: ["862c21b6-ee0a-4aad-bbcc-c475b95e7ddd", "FIX.1442, 1446: const table, damaged game files", "fix-1534-drag"]
stage: "handed-over"
branch: "fix/1442-1446-client-1223@c9e9a715a4"
worktree: "strange-wright-b66be2"
stage_note: "ready for coordinator; needs the bake after tonight's (8f, 8g, 8t)"
assignment: {"session": "862c21b6-ee0a-4aad-bbcc-c475b95e7ddd", "name": "FIX.1442, 1446: const table, damaged game files", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "strange-wright-b66be2", "branch": "fix/1442-1446-client-1223@c9e9a715a4", "started": "2026-12-23T19:28:10Z"}
---

# FIX.1446 — A damaged block of a compressed game file can be read as good data
## Goal and scope

Request: the reviewer of PERF.168, 2026-12-22 (`<storage>/perf/world-store-1221/perf168/review-fixes.md`, Minor), filed at Performance's request
Outcome: a compressed game file with a damaged block is refused with its name, never read as good data. Covers every file the game reads through `FileAccess.open_compressed` (twins, row files, `map.var`). No work started
Depends on: none
Constraints: ADR 0310 and ADR 0464 (the game's binary files)

Fact and owner: `world.row_tables`, `map.room_table` and the world pack's twins row in docs/contracts/facts.json

## Acceptance

- A file with a corrupted block after the first is refused, with an error that names it; the same for a truncated file.
- Reading a good file costs no measurable time more at the start.

## Decisions and evidence

By reading Godot 4.7.2 only, not reproduced: after a corrupt deflate block that is not the first, `FileAccess.get_buffer` returns -1, the resize to -1 fails and `get_var` decodes a partly unwritten buffer (`file_access_compressed.cpp:297`, `file_access.cpp:561-564`).
First step: reproduce it by damaging the last block of a copy of `map.var`. Possible answers, none chosen: a checksum in the file's head, or the manifest's sums checked when a pack is installed.

## Handoff / resume

Updated: 2026-12-22
Implemented: nothing
Next action: reproduce, then refine
Blockers / unverified: the fault itself is not shown by a run

## Note 2026-12-23

Reproduced on 8a95ef35cc (old readers, tests/compressed_file_smoke.gd, Godot 4.7.2 on the test machine): damage in blocks 2 to 6 of a 6-block file and files cut to 22, 7873, 11650 and 15745 of 15746 bytes were answered as a value; only damage in block 1 was refused. OverlayCompiled and LandInputsFile took a damaged last block as good. Cause: FileAccessCompressed answers -1 for a block that does not inflate, File.get_buffer() keeps the unwritten buffer, get_var() decodes it. Fix: CompressedFile (src/shared/core/compressed_file.gd) reads the GCPF layout itself, each block's zlib checksum, its size and the value's length checked; the four readers use it and test_world_pack_twins.py forbids open_compressed( in src. perf/168-room-table-packed adds another such read (room_table.gd:440): the branch that lands second switches it.

## Note 2026-12-23

Read time, medians of 5 summed over rooms, edges, layout, overlay, ways, surface, world (.var), test machine: from an ordinary thread (as the map load) 1171 ms new against 1386 ms with the engine's reader, values equal; inside a worker pool task 1596 against 1332 ms, where FanOut runs the blocks one by one.

## Independent review 2026-12-23 · 57b682268c0b · Fresh Opus reviewer

- reviewer: Fresh Opus reviewer
- model: opus
- day: 2026-12-23
- sha: 57b682268c0b
- verdict: land
- check: compressed_file_smoke, test_world_pack_twins.py
- source: storage/topics/stabilize-1223/review-1442-1446.md
- recorded_by: 862c21b6-ee0a-4aad-bbcc-c475b95e7ddd

## Independent review 2026-12-23 · c9e9a715a46f · Fresh Opus reviewer

- reviewer: Fresh Opus reviewer
- model: opus
- day: 2026-12-23
- sha: c9e9a715a46f
- verdict: land
- check: compressed_file_smoke, test_world_pack_twins.py
- source: storage/topics/stabilize-1223/review-1442-1446.md
- recorded_by: 862c21b6-ee0a-4aad-bbcc-c475b95e7ddd
