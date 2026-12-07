---
id: "FIX.982"
kind: "fix"
status: "open"
priority: "P3"
area: "bake"
renamed_from: []
owner: "unassigned"
---

# FIX.982 — The story cache never keeps shifts: every pass forks its window workers and a fork is marked unseen
## Goal and scope

Bake speed. bake/story_cache.py registers os.register_at_fork(before=_note_fork) (line 104), and _note_fork marks the running record
"forked a worker" as unseen; every land-bake pass forks its height-window workers, so record.unseen is never empty and keep (line 411)
logs "a pass forked a worker and read the land back, whose code the record does not see: nothing kept". No bake ever keeps the
passes' shifts, so both trial passes (trial-a, trial-b) run in every bake, warm or cold. A warm no-change bake of main 69554459bb
(<storage>/bake-model/switch/BAKE-CLOCKS-nochange1207.md) logged "story cache: no shifts kept under this key" in both runs.

Owned paths: bake/story_cache.py, tools/world_bake.py (the passes' fork).

Fact and owner: none (a bake cache, the bake's own).

## Acceptance

- A fork whose child's code the record does see (the window workers run code under the recorded root) no longer marks the record
  unseen; a record is still not kept where a pass runs code the record cannot see.
- A second identical bake reads the passes' shifts back and runs no trial pass.

## Validation

A rule test in tests/ for the fork case; the step-5 log of the second of two identical bakes says the shifts were read back.

## Decisions and evidence

- 2026-12-07, the Bake reshaping coordinator through the laptop coordinator: file as P3, bake speed/safety (the warm read-back
  worker's finding, fix/warm-read-back).

## Handoff / resume

Updated: 2026-12-07
Commit: none
Implemented: none
Validation: none
Next action: decide how a forked window worker's code reaches the record (record in the child and merge, or key the windows' code)
Blockers / unverified: none
