---
id: "FIX.983"
kind: "fix"
status: "superseded"
priority: "P3"
area: "bake"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.983 — Later bake passes' height windows key on the first pass's parent reads: read recording stops after the first fork
## Goal and scope

Bake safety. tools/world_bake.py (line 597) stops the process's read recording (reads.stop(ctx.reads)) once the first pass has worked
out its window regions; the later passes' height windows key on the first pass's parent reads. No stale read-back happens today: the
only read a later pass adds, the shifts file, is keyed by its value. Nothing enforces that: a later pass that reads a new file would
read back a window whose key does not hold that file.

Owned paths: tools/world_bake.py, bake/reads.py.

Fact and owner: none (a bake cache, the bake's own).

## Acceptance

- Each pass's windows key on the reads of that pass; or a check stops the bake when a pass reads a file outside the recorded reads
  after recording stopped.
- A rule test: a later pass that reads a file the first did not changes its windows' key (or is refused).

## Validation

A rule test in tests/ (test_warm_read_back.py's shape: the real world_bake.main() up to the windows).

## Decisions and evidence

- 2026-12-07, the Bake reshaping coordinator through the laptop coordinator: file as P3, bake speed/safety (the warm read-back
  worker's finding, fix/warm-read-back).

## Handoff / resume

Updated: 2026-12-07
Commit: none
Implemented: none
Validation: none
Next action: choose between per-pass reads and a refusal after recording stops
Blockers / unverified: none

## Superseded 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): a rewrite replaced the cause. Evidence: reads.stop gone from tools/world_bake.py; a46ea9b767 FIX.995 height windows keyed by value.
