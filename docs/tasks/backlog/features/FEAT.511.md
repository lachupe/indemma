---
id: "FEAT.511"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "f4e0167c1432 2026-12-05"
stage: "shots"
stage_note: "landed 2026-12-05; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FEAT.511 — Release download parts of about 100 MB, and files of the same bytes uploaded once
## Goal and scope

The user, 2026-12-05, looking at the v0.0.1 release page, on the two parts of launcher.exe: "Whats the point of
splitting 27MB file?" and "For the next releases, make parts like 100Mb big". A release's download parts (the zstd
chunks of tools/release/compress.py, the GitHub release assets and R2 delta objects) were 64 MiB of raw input each, and
launcher.exe / indemma.exe (launcher.x86_64 / indemma.x86_64), the same bytes, were compressed and uploaded twice.

Owned paths: tools/release/compress.py (the chunk size and names), tools/release/publish_base.py and publish.py (each
name uploaded once). The launcher's format does not change: it fetches a chunk by the name the signed manifest gives
and checks its sum; LauncherPlan already accepts two files naming one chunk of one sum, and raw chunks up to 2^28.

Fact and owner: "a release file's bytes" (FIX.802): tools/release/build.sh and compress.py.

## Acceptance

- A chunk is 128 MiB of RAW input (compress.CHUNK); compressed it is about 30-100 % of that, about 80 MB on average,
  never more than about 128 MB. A file that fits in one chunk is one chunk, `.zst.0`.
- A chunk's name carries the chunk size (`<file>.<sha12>.128m.zst.<n>`), so a name never stands for other bytes when
  the size changes (R2's delta is keyed by name; compress --previous reuses by name).
- Files of the same bytes share their chunks: made once, named once in each file's `chunks`, uploaded once.

## Validation

tests/test_release_delta.py (twins share chunks, one-chunk file is .zst.0, another size gives other names, CHUNK is
128 MiB); tests/launcher_chunks_smoke.gd (compress at a small size, install from chunks); quick_gate.

## Decisions and evidence

- 2026-12-05, the Release build session (technical): the limit counts RAW bytes (a cut by compressed size would need a
  trial compression of every piece); 2^27 keeps the frame's window within Godot's decoder limit (2^27), where a larger
  raw size would pass it.

## Handoff / resume

Updated: 2026-12-05 CET
Commit: branch fix/publish-base-draft
Implemented: compress.py CHUNK 128 MiB raw, WINDOW_LOG 27, size label in chunk names, shared chunks for same-sum files.
Validation: python release tests pass (103); Godot smokes in the gate.
Next action: the next release build uses it (the first build after this has new chunk names for every file).
Blockers / unverified: none

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture at all, and none can show it: release chunk sizes and single upload of same-byte files
Missing view: not a room picture: the next release's manifest and asset list: chunks near 100 MB (not 64 MiB), launcher.exe and indemma.exe naming one shared chunk uploaded once
