---
id: "FIX.988"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "c40ec2979d7d 2026-12-11"
stage: "shots"
branch: "fix/988-codex"
stage_note: "landed 2026-12-11; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.988 — World files not byte-stable: ways.json.gz, side_ways.json.gz and room_land.json.gz carry the gzip header's time (write them with mtime=0)
## Goal and scope

Two bakes of the same inputs ship different bytes for three world files, only because the gzip header holds the write time:
ways.json.gz (bake/way_records.py write(); bake/steps/bake_ways.gd writes the first copy through Godot's GZIP compress), side_ways.json.gz
(bake/side_frames.py WAYS_FILE) and room_land.json.gz (tools/land_compile.py dump()). A byte compare of two world packs then
names files whose contents are equal. Owned paths: those writers.

Fact and owner: the world pack's files (bake/manifest.py OUTPUTS).

## Acceptance

- A world file written as gzip holds no time: Python writers use gzip.GzipFile(..., mtime=0) (one helper, not three copies).
- Two bakes of the same inputs give byte-equal ways.json.gz, side_ways.json.gz and room_land.json.gz.

## Validation

A unit test per writer (or the one helper): two writes of one doc are byte-equal; then the next no-change package's world pack compare.

## Decisions and evidence

- nb1207h vs nb1207f proof (arch worker, 2026-12-07): 42 of 46 world files byte-equal. ways.json.gz, side_ways.json.gz and
  room_land.json.gz differ only in the gzip header's time: their contents are byte-equal (zcat | cmp). The fourth file is FIX.989.

## Handoff / resume

Updated 2026-12-11 CET by Codex on `fix/988-codex`.

- The changes are uncommitted because Git could not create the worktree's index lock on the read-only filesystem.
- `bake/shared/gzip_io.py:gzip_writer` owns Python gzip output for the world and writes headers with zero time and no filename.
  The Python writers in `bake/` and `tools/` use it, including the edge exports that previously compressed through zlib.
  The Linux launcher archive keeps its existing fixed timestamp.
- The Godot ways step writes the first copy. The Python ways step writes the world-pack copy. Godot 4.7.2 already emits
  a zero timestamp and no filename through zlib's default gzip header.
  [Godot compression source](https://raw.githubusercontent.com/godotengine/godot/4.7.2-stable/core/io/compression.cpp#L61-L83),
  [zlib manual](https://www.zlib.net/manual.html#Advanced).
- The gzip unit tests, facts check, and targeted Python suites passed. Direct fixture writes produced identical gzip bytes
  for all three ticket files. The release publish suite hit a forkserver socket permission error during setup. A direct
  Linux launcher archive check passed for byte equality, the fixed header timestamp, and the extracted payload.
- The next no-change package still needs the world-pack comparison.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (c40ec2979d 2026-12-11 World files written as gzip carry no time: one writer, bake/shared/gzi); not re-verified by picture.
