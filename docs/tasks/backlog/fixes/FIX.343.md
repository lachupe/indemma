---
id: "FIX.343"
kind: "fix"
status: "done"
priority: "P2"
area: "bake/disk"
renamed_from: []
owner: "unassigned"
closed: "2026-11-02"
---

# FIX.343 — A killed planes stage leaves its 8 GB scratch folder behind

## Problem

tools/planes_faces_stage.py's run() makes its scratch folder (`store_paths.scratch_dir("planes_faces_")`, about 8 GB of
pickled tile windows) and removes it in a `finally`. A stage that is killed (SIGKILL, a timeout, a profiler run stopped,
the machine rebooted) never reaches the `finally`, so the folder stays. On 2026-11-01 seven of them (about 56 GB) filled
storage/tmp and the disk reached 99%; a release bake had died earlier with "No space left on device".

## Fix at the source

The next stage removes what a dead stage left: at start, delete every `planes_faces_*` scratch folder whose owner process
is gone (record the pid in the folder when made, check it is not alive), never one of a live stage. A test makes a folder
with a dead pid and one with a live pid and checks only the dead one goes.

## Acceptance

- No `planes_faces_*` folder outlives its process by more than the next planes stage's start.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
