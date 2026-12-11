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
stage_note: "Both gate regressions pass the targeted Python checks. The worktree index is read-only."
---

# FIX.990 — Piece store: drop kinds no step owns
## Goal and scope

The user, 2026-12-07, requested a P3 ticket for "orphan store pieces" — "drop kinds no step owns".

Remove computed piece kinds that no current step owns. A retired kind must not survive indefinitely in an existing store after its producing step or output is removed. Apply the ownership rule at the store lifecycle's source rather than keeping a hand-maintained list of retired kinds.

Area: the step manifest, piece store, and the bake driver's `begin()` transaction.

Fact: `bake.piece_kind_owner` in the step manifest, which implements the one-owner-per-kind rule of [ADR 0256](../../../adr/0256-bake-results-live-in-a-local-piece-store-inputs-stay-text-in-git.md) and [FEAT.517](../features/FEAT.517.md).

## Acceptance

- A kind no current step owns is dropped from the computed piece store.
- Kinds still owned by current steps retain their pieces.
- Cleanup follows current ownership, so retiring another kind needs no new special case.

## Validation

Use temporary stores to verify write refusal, retention across opens, cleanup at bake begin, and a verifier water-window miss and commit. Check the CLI's accepted namespaces and refusal of undeclared names without running a bake.

## Decisions and evidence

Duplicate search: `task_index.py find` for "orphan", "orphaned", "orphan store", "step owns", "obsolete kind" and "no longer owned" found no record covering this scope. FEAT.517 covers ownership guards, not retirement cleanup.

The Bug Fixes session decided on 2026-12-11 that the step manifest declares each step's piece kinds in one place. The FEAT.517 guard checks the current declaration on every write. The bake driver removes kinds with no current owner when it starts the ingest transaction. [Architecture decision](../../../adr/0321-the-step-manifest-owns-piece-kind-declarations.md)

Its numbered ID was reserved through origin.

## Handoff / resume

- Review follow-up on `fix/990-codex`, based on `3ebcad8e8f`. A1 declares both verifier sheet kinds and exercises a water-window miss and commit through the verifier on a temporary store.
- A2 makes constraint readback, the change report, and far-level input readback read-only when opening their own handles. Only `begin()` invokes orphan cleanup. The ingest transaction removes the orphan pieces and their outputs index entries while preserving the journal and owned piece sequences.
- A3 and A4 derive the tile, pass, and receipt families from the active declarations shared with the world driver and release recipe. The CLI rejects undeclared namespaces during parsing. Tests cover both open modes, cleanup of retired kinds, rollback after failed ingest, and accepted and rejected CLI names.
- Verification used temporary stores. All requested files passed, with 182 tests passing across 15 files run separately. The additional far-level file passed 16 of 17 tests. Its terminal-tile check flags the manifest's kind declaration and also fails with the manifest from `3ebcad8e8f`. The facts registry check passed.
- The A1–A4 changes are in `1a7284757b`.

## Gate follow-up on `1a7284757b`

- Release, baseline, quick world and preview invoke `python3 -m bake.recipe` from the repository root.
  The recipe uses normal package imports, so the layering test can keep its existing rule.
- The manifest declares `drawn_by` alongside the far-level tile record suffixes. The store still recognizes
  `far_levels.drawn_by` with the same owner. The declaration expresses ownership as a namespace and suffix pattern,
  so the terminal-tile test's search for consumer references stays intact without a manifest exemption.
- Serial Python checks passed with 275 tests and one skipped pack check that requires the real store checkout.
  The far-level, piece store, ownership, store reads, tile records, verifier, and step replay fixtures used temporary
  stores. Release recipe checks used dry-run output. The full gate and the bake-dependent way-sides check remain pending.
- Git could not create the worktree index lock on the read-only filesystem, so this follow-up is uncommitted.
  The last commit needs `Fixes: FIX.990` followed by `Co-Authored-By: Codex <noreply@openai.com>`.
