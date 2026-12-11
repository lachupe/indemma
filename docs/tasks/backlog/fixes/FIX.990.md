---
id: "FIX.990"
kind: "fix"
status: "open"
priority: "P3"
area: "bake"
renamed_from: []
owner: "unassigned"
stage: "fixing"
branch: "fix/990-codex"
stage_note: "Python checks passed. Commit blocked by the read-only worktree index."
---

# FIX.990 — Piece store: drop kinds no step owns
## Goal and scope

The user, 2026-12-07, requested a P3 ticket for "orphan store pieces" — "drop kinds no step owns".

Remove computed piece kinds that no current step owns. A retired kind must not survive indefinitely in an existing store after its producing step or output is removed. Apply the ownership rule at the store lifecycle's source rather than keeping a hand-maintained list of retired kinds.

Area: the step manifest and piece store lifecycle in `bake/shared/manifest.py` and `bake/shared/store.py`.

Fact: `bake.piece_kind_owner` in the step manifest, which implements the one-owner-per-kind rule of [ADR 0256](../../../adr/0256-bake-results-live-in-a-local-piece-store-inputs-stay-text-in-git.md) and [FEAT.517](../features/FEAT.517.md).

## Acceptance

- A kind no current step owns is dropped from the computed piece store.
- Kinds still owned by current steps retain their pieces.
- Cleanup follows current ownership, so retiring another kind needs no new special case.

## Validation

Use a temporary store to verify write refusal, orphan cleanup on open, retention of owned pieces, and idempotence. Check the writers' piece kinds against the manifest without a bake.

## Decisions and evidence

Duplicate search: `task_index.py find` for "orphan", "orphaned", "orphan store", "step owns", "obsolete kind" and "no longer owned" found no record covering this scope. FEAT.517 covers ownership guards, not retirement cleanup.

The Bug Fixes session decided on 2026-12-11 that the step manifest declares each step's piece kinds in one place, using patterns for derived names. The FEAT.517 guard checks the current declaration on every write. Opening a writable store removes kinds with no current owner. The edge transformer's retired-kind list is deleted. [Architecture decision](../../../adr/0321-the-step-manifest-owns-piece-kind-declarations.md)

Its numbered ID was reserved through origin.

## Handoff / resume

- Implemented on `fix/990-codex` on 2026-12-11. The manifest owns the exact and derived kind declarations. Transaction writes, removals and buffered writes use the same guard.
- `begin()` already opens a writable store. The open removes orphan pieces and their outputs index entries together, while preserving the journal and the sequence of owned pieces.
- 196 Python tests passed across 17 files, one file at a time. `tests/test_piece_store.py` covers refusal, ownership changes in existing rows, orphan cleanup and idempotence. `tests/test_piece_kinds.py` checks current writers using their source and kind functions. The facts registry check passed and its table was regenerated. Verification used temporary stores.
- Committed by the Bug Fixes session; the ADR is 0321.
- The last commit needs `Fixes: FIX.990` followed by `Co-Authored-By: Codex <noreply@openai.com>`.
