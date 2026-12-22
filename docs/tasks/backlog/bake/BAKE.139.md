---
id: "BAKE.139"
kind: "bake"
status: "open"
priority: "P3"
area: "bake"
renamed_from: ["FIX.1096"]
owner: "Bake reshaping"
---

# BAKE.139 — Piece store: a step drops the kinds it no longer writes at its end
## Goal and scope

FIX.990 (bake begin drops a kind whose writer is no recipe step) leaves one case open: a kind whose writer is a live step
that no longer writes it. Bake reshaping's rule (2026-12-11): "After a step's run, its record["kinds"] says what it wrote;
a kind whose writer is that step but which the run no longer writes is stale, and can be dropped at the step's end, so the
edges RETIRED hand list can go."

Owned paths: bake/step_run.py (the step's end), bake/shared/store.py, bake/edges/transform_edges.py (RETIRED removed).

Fact and owner: `bake.piece_kind_owner` (`bake/bake_store_driver.py:recipe_writer`, FIX.990); extend its row.

## Acceptance

- At a recorded step's end, every kind the store holds with that step as writer and not in the run's record["kinds"] is
  dropped (pieces and outputs index lines; the journal keeps them).
- transform_edges.py's RETIRED list is deleted, and a forbid in the fact row keeps it gone.
- A kind the step still writes is never dropped (record["kinds"] must hold every write, forked workers and children included).

## Validation

Temporary stores: a step that stops writing a kind loses it at its end, its other kinds stay. No bake from a worker.

Named checks: tests/test_piece_store.py asserts that a kind whose writer is a step but is no longer in its record kinds is dropped at the step's end, and a kind the step still writes is kept.

## Decisions and evidence

Split from FIX.990 by the coordinator on 2026-12-11 so that pkg29 is not held: "Do NOT extend this branch with (2): pkg29 is
waiting." FIX.990's redo: fix/990-codex @ 8772ee5218, ADR 0321.

## Handoff / resume

Updated: 2026-12-11 CET
Commit: none
Implemented: nothing yet
Validation: none
Next action: Bake reshaping builds it after pkg29
Blockers / unverified: whether every write reaches record["kinds"] (workers, children) must be checked first
