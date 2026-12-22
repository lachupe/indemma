---
id: "BAKE.144"
kind: "bake"
status: "open"
priority: "P2"
area: "fix"
renamed_from: ["FIX.1141"]
owner: "unassigned"
---

# BAKE.144 — found.json facts.aloft has no reader: stop writing it
## Goal and scope

Bake reshaping, 2026-12-14: "facts.aloft cleanup (no bake or runtime reader; found writes it)".

Filed for Bake reshaping, 2026-12-14 (goal 7, bake track). Records only; evidence gathered read-only on main 2b7852a4e1. Goal 7 (Bake reshaping track); stage backlog.

Fact and owner: see Decisions and evidence (cleanup of an existing fact; no new fact).

## Acceptance

- found.json no longer carries `aloft`: the writer, both FACTS lists and the log line drop it; the found tool's next run removes it from the data (one designated writer).
- Since the key enters found.json's data sum, its removal rebakes once; no other change of the data.

## Validation

The named tests of the change plus tools/quick_gate.sh; bake-touching changes go through the coordinator's package (workers do not bake).

Named checks: tests/test_found_layer_sum.py asserts that found.json no longer carries `aloft` in its facts or its data sum.

## Decisions and evidence

- Writer: bake/steps/found_tool.gd:296 `"aloft": aloft_rooms()` (defined :599); listed in bake/layout/found_layer.gd:9 and bake/layout_py/found_review.py:33 `FACTS`; found_tool.gd:56 notes the diff has no entry type for it, so it is never reviewed; log line :377-380.
- data/overlays/found.json holds the key today (2 occurrences).
- No reader of found.json's `aloft` list in bake/, src/ or tools/. Not the same thing: bake/room_rules/room_facts/facts.py:130 (per-room `stands_aloft`), bake/steps/bake_answer.gd:142-149 (the answer builds its own list), face_depth.py:20 (a step key).

## Handoff / resume

Updated: 2026-12-14
Commit: none (record only)
Implemented: nothing yet
Validation: none
Next action: pick up on the bake track
Blockers / unverified: evidence lines read on main 2b7852a4e1; callers not opened one by one may add more

## Refresh 2026-12-22

Two lists have this name in data/overlays/found.json. Delete only `facts.aloft` (301 rows, no reader). Keep `bake.aloft` (94 rows): bake/room_rules/aloft_tree.py:32 reads it since 7e020ce61d (FIX.1120, lone rooms up a tree).
