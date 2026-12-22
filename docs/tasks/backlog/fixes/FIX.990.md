---
id: "FIX.990"
kind: "fix"
status: "done"
priority: "P3"
area: "bake"
renamed_from: []
owner: "unassigned"
landed: "8772ee5218da 2026-12-12"
closed: "2026-12-16"
---

# FIX.990 — Piece store: drop kinds no step owns
## Goal and scope

The user, 2026-12-07, requested a P3 ticket for "orphan store pieces" — "drop kinds no step owns".

Remove computed piece kinds that no current step owns. A retired kind must not survive indefinitely in an existing store after its producing step or output is removed. Apply the ownership rule at the store lifecycle's source rather than keeping a hand-maintained list of retired kinds.

Area: the step manifest, piece store, and the bake driver's `begin()` transaction.

Fact: `bake.piece_kind_owner` (`bake/bake_store_driver.py:recipe_writer`), which implements the one-owner-per-kind rule of [ADR 0256](../../../adr/archive/0256-bake-results-live-in-a-local-piece-store-inputs-stay-text-in-git.md) and [FEAT.517](../features/FEAT.517.md).

## Acceptance

- A kind no current step owns is dropped from the computed piece store.
- Kinds still owned by current steps retain their pieces.
- Cleanup follows current ownership, so retiring another kind needs no new special case.

## Validation

Use temporary stores to verify write refusal, retention across opens, cleanup at bake begin, and a verifier water-window miss and commit. Check the CLI's accepted namespaces and refusal of undeclared names without running a bake.

## Decisions and evidence

Duplicate search: `task_index.py find` for "orphan", "orphaned", "orphan store", "step owns", "obsolete kind" and "no longer owned" found no record covering this scope. FEAT.517 covers ownership guards, not retirement cleanup.

Superseded the same day by Bake reshaping's one-owner design: a kind belongs to the writer its pieces carry, and bake begin drops a kind whose writer is no recipe step. [Architecture decision](../../../adr/archive/0321-a-piece-kind-belongs-to-its-writer-bake-begin-drops-kinds-no-recipe-step-writes.md)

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

Slice 2026-12-11 (bug fixes session): merged with main and gated (d26015d439, PASSED), but held out of pkg28: it conflicts
with perf/36-bake-step in bake/recipe.py, bake/shared/manifest.py, bake/shared/step_rows.py and the ADR index. It goes in
pkg29, the warm-skip proof. Bake reshaping's two requirements, to meet after pkg28 lands and main is merged again:
1. Derive the declared piece kinds from the rows pkg28 brings (folders.json rows, manifest.declared_files, the step records'
   kinds), not from a second hand list.
2. A test that every kind a recorded step read or wrote is declared; otherwise bake begin drops it and every later step
   re-runs, which spoils the warm-skip proof.
The manifest and step_rows merge is agreed with Bake reshaping at that point.
Bake reshaping's design (2026-12-11), to build after pkg28: one owner. After pkg28 a step is declared only in its
bake/folders.json row (steps.<folder>.rows.<step>: code, data, callers), and manifest.STEP_CODE is built from the rows. So
no PIECE_KINDS/PIECE_PATTERNS lists in manifest.py: a step's row carries "kinds" (plus a pattern where tile stages make the
names), manifest derives PIECE_KINDS and piece_owner, and a test fails on two owners. Check first whether the store already
names each piece's writer (step_run's tx.put(kind, KEY, row, step_name(tag)), the 4th argument). If every piece carries it,
the drop becomes "a kind whose writer is no step in the recipe", derived, with no list. Test: every kind in a recorded
step's record["kinds"] has an owner. After pkg28, manifest.py and step_rows.py are runner files (ADR 0324): editing them
re-keys no step. Bake reshaping checks the merge diff of recipe.py, manifest.py and step_rows.py.

Slice 2026-12-11 (redo on pkg28, 0593da5675): Bake reshaping's one-owner design. The branch's PIECE_KINDS/PIECE_PATTERNS
list, the manifest-based guard, the CLI namespace choices and the step_rows/recipe moves are gone: every file they touched is
pkg28's again. What stays: `Tx.writers()` (each kind's writer, by the store's own `by`, else the outputs index's step) and
`Tx.drop_orphan_kinds(owned)`, called only by `bake_store_driver.begin()` in the ingest transaction with `recipe_writer`
(the ingest, `step_run.step_name(tag)` of a recipe tag, or a name `manifest.code_row()` resolves); the journal keeps the
history. Readers open read-only (far levels, constraint readback, the change report). On the landing store (202 kinds) the
drop would remove nothing. Tests (tests/test_piece_kinds.py): the drop on a temporary store, two writers fail, and
requirement 2 on the checkout's own store (read-only; passed on the landing store). Left open: a kind a live step stopped
writing is not dropped by begin (its writer is still a step); the edge step's RETIRED list stays for those.

### Closed 2026-12-16
Closed on the user, 2026-12-16: "Yes, do as you said, close and put stuff on acceptance tab." Nothing to see in the game (test, tool or absorbed); see storage/branch-review-1216/topics-audit.md.
