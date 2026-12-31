---
id: "BAKE.141"
kind: "bake"
status: "done"
priority: "P2"
area: "fix"
renamed_from: ["FIX.1138"]
owner: "unassigned"
user_word: {"quote": "YES", "day": "2026-12-31", "source": "session Performance tickets, answer to: may I close the 20 finished bake tickets?", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
---

# BAKE.141 — Ground foot records carry an always-empty watch list (bake/layout_py/ground_model.py)
## Goal and scope

Bake reshaping, 2026-12-14: "the ground watch lists are always empty".

Filed for Bake reshaping, 2026-12-14 (goal 7, bake track). Records only; evidence gathered read-only on main 2b7852a4e1. Goal 7 (Bake reshaping track); stage backlog.

Fact and owner: see Decisions and evidence (cleanup of an existing fact; no new fact).

## Acceptance

- A foot's watch list is either filled by the Python bake as the GDScript did, with a reader that uses it, or the key and its GDScript builder are deleted.
- No record key is written that nothing reads (with BAKE.135 if the GDScript goes).

## Validation

The named tests of the change plus tools/quick_gate.sh; bake-touching changes go through the coordinator's package (workers do not bake).

Named checks: a new test: test_ground_foot_no_empty_watch.py (to be written by the fix: no ground foot record carries a watch list that nothing reads, and no record key is written that nothing reads).

## Decisions and evidence

- bake/layout_py/ground_model.py:60-64 `feet()` writes `"watch": PackedStringArray()` into every foot (space) record, so the list is always empty on the Python path.
- The GDScript twin fills it: bake/ground/ground_model.gd:36-47 and `spaces_index` (:149-185): the front way's room and `to`, or the space's members.
- No reader of a foot's `watch` key was found in bake/ or src/ (the `watch` hits in src/runtime are other things: doors, vitals, comms).

## Handoff / resume

Updated: 2026-12-14
Commit: none (record only)
Implemented: nothing yet
Validation: none
Next action: pick up on the bake track
Blockers / unverified: evidence lines read on main 2b7852a4e1; callers not opened one by one may add more

## Refresh 2026-12-22

One step left: the empty `watch` value is written at bake/layout_py/ground_model.py:63 only, and nothing reads it. The GDScript twin moved to tools/found_gd/ground/ and is used by tests, no bake step. Delete the key.

## Audit 2026-12-30

Done by 2dbbd2160b (FIX.1625): the watch list is filled and ground_discovery.gd reads it. Do NOT delete the key as the refresh of 2026-12-22 says. <storage>/bake-improve-1230/audit/C.md

## Closing reason 2026-12-31

On main: 2dbbd2160b fills the watch list and the game reads it.

## Closed by the user, 2026-12-31

> YES

Source: session Performance tickets, answer to: may I close the 20 finished bake tickets?. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
