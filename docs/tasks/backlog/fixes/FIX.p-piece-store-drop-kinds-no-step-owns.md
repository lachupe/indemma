---
id: "FIX.p-piece-store-drop-kinds-no-step-owns"
kind: "fix"
status: "open"
priority: "P3"
area: "bake"
renamed_from: []
owner: "unassigned"
---

# FIX.p-piece-store-drop-kinds-no-step-owns — Piece store: drop kinds no step owns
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

Filed provisionally because origin was unreachable. Reserve its numbered ID with `task_index.py assign` before landing; the provisional ID is not landable.

## Handoff / resume

Updated: 2026-12-07
Commit: ticket only
Implemented: nothing; P3 intake only
Validation: duplicate search only; no tests, bake or store mutation
Next action: reserve the numbered ID when origin is reachable, then leave queued at P3
Blockers / unverified: numbered ID reservation; no orphan count or runtime reproduction supplied
