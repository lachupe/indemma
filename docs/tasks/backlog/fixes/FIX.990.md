---
id: "FIX.990"
kind: "fix"
status: "open"
priority: "P3"
area: "bake"
renamed_from: []
owner: "unassigned"
---

# FIX.990 — Piece store: drop kinds no step owns
## Goal and scope

The user, 2026-12-07, requested a P3 ticket for "orphan store pieces" — "drop kinds no step owns".

Remove computed piece kinds that no current step owns. A retired kind must not survive indefinitely in an existing store after its producing step or output is removed. Apply the ownership rule at the store lifecycle's source rather than keeping a hand-maintained list of retired kinds.

Area: the piece store's ownership and cleanup lifecycle (`bake/store.py` and its driver); exact implementation paths remain to be established. No individual room is implicated.

Fact and owner: the existing one-owner-per-kind rule of [ADR 0256](../../../adr/0256-bake-results-live-in-a-local-piece-store-inputs-stay-text-in-git.md) and [FEAT.517](../features/FEAT.517.md); no new room fact.

## Acceptance

- A kind no current step owns is dropped from the computed piece store.
- Kinds still owned by current steps retain their pieces.
- Cleanup follows current ownership, so retiring another kind needs no new special case.

## Validation

On the test machine, exercise an existing store with an orphan kind and a currently owned kind; confirm the orphan is removed, the owned pieces remain, and repeating cleanup changes nothing. This intake ran no tests.

## Decisions and evidence

Duplicate search: `task_index.py find` for "orphan", "orphaned", "orphan store", "step owns", "obsolete kind" and "no longer owned" found no record covering this scope. FEAT.517 covers ownership guards, not retirement cleanup.

Its numbered ID was reserved through origin.

## Handoff / resume

Updated: 2026-12-10 (bug fixes session, review of Codex's slice)
Commit: WIP on `fix/990-orphan-kinds` (not for landing)
Implemented (Codex): per-step `pieces` / `piece_families` in bake/manifest.py STEP_CODE, manifest.piece_owner(), Tx.prune_orphan_kinds()
at bake begin; transform_edges.RETIRED and its test removed.
Validation: tests.test_piece_store green (10). Review, read-only against the local stores: piece_owner() names no owner for
`room_fact_reads`, a live kind (transform_rooms.READS, 30035 pieces in the landing store), so the prune would delete it at every bake
begin. Every other kind it finds orphaned is retired for real (edge_named/edge_rank/edge_view/front_stair, the land.land.*.inputs/result
pieces last written at seq ~400, solve_regions.window).
Next action: before landing, the table must not be able to drift. A hand list of kinds that deletes whatever it misses turns a forgotten
entry into silent data loss. Make the declared owner the guard: Tx._guard() takes the owner from manifest.piece_owner() (not from
the first row written), and a put of a kind no step declares raises. Then the prune and the guard read one table, and a new kind fails
its first bake instead of being dropped at the next. That changes the store's guard for every writer (and the tests' made-up kinds), and
it touches bake/ files PERF.91's folder move shifts: agree it with Bake reshaping first. Add `room_fact_reads` to the rooms row.
Blockers / unverified: PERF.91's bake folder move (ask Bake reshaping before touching bake/store.py, bake/manifest.py).
