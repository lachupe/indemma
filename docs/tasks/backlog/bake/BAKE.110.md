---
id: "BAKE.110"
kind: "bake"
status: "done"
priority: "P1"
area: "perf"
renamed_from: ["PERF.91"]
owner: "unassigned"
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# BAKE.110 — Bake code in per-step folders, pieces keyed by the code they ran
## Goal and scope

The bake's code is split into one folder per step (or per piece kind), each holding the code only that step runs, plus one small
shared folder. A contract test forbids imports across step folders without an allowlist entry giving the reason. Each kept piece is
keyed by the code it actually ran, not by its step's whole import graph. Decision: ADR 0314 (the user, 2026-12-10). Owned paths:
bake/, tools/world_bake.py, bake/manifest.py (CODE, CODE_STOP, STEP_CODE, code_key), a new contract test.

Fact and owner: none (the bake's code structure, no map fact).

## Acceptance

- Every bake module lives in a step folder or in the shared folder. A module that only one step imports is in that step's folder.
- The contract test forbids an import from another step's folder that has no allowlist entry with a reason. The allowlist ratchets
  down.
- A step reaches another step's results only through the piece store.
- Each kept piece (heights and water windows, planes and paint tiles, side and frame pieces) is keyed by its own code closure. A
  cave shell module is outside the closure of the heights windows, water, planes and paint. Shown by a test on the closures, no
  bake needed; the next landing bake that changes a cave shell file confirms it in its read-back lines.
- One code rule for every piece, with the whole-step code key deleted from window_shared() and its like (ratchet 0).

## Validation

The tests of the touched modules plus the new contract test; the proof on the files of a kept bake, byte for byte where nothing shall change; the reviewed branch rides in the next normal bake (ADR 0524).
The move changes every code key once, so the bake that carries it is a cold one.

## Decisions and evidence

- 2026-12-10, pkg21bake (cave_shell/field.py, cave_shell/secrets.py, frame_land.py changed) solved every heights window, water
  window, land planes tile, paint tile and side piece again: `<storage>/bake-model/switch/PERF79-PKG21-WHY.md`.
- Measured on main 2f2abe0b81: 162 of 337 bake modules are in the code of 17 steps at once. Paint reaches the cave shell through
  paint_stage → surface_io → house_pads → side_small → side_compose → way_records → cave_shell. Ground owners reach it
  through frame_land. world_bake imports cave_shell directly.
- 2026-12-10, the user on rules shared between steps: "dont make all rules into one library. create files for each. to separate them
  even on file basis or so". So: one rule per file, kept in the folder of the step that owns the fact, and declared file by file by
  each step that uses it (bake/folders.json `imports`). Libraries hold machinery only. A step that needs another step's result
  reads its pieces.
- Order (the user's): (a) folders, contract test, dependency review; then (b) keys by the code each piece ran.

## Price

The user, 2026-12-10: "May it be sonnet workers and opus orchestrating and planning of the steps?" Opus (the bake reshaping
session) plans, briefs and reviews. Sonnet workers do the moves and the build, at most two at a time, all on one branch.

- (a1) Dependency map and folder plan: Opus itself, about half a day. A Fable (medium) adviser on the folder plan only, once,
  because the folders decide the bake's structure for a long time. Output, written to a note before any move: who imports what;
  the folders; the cuts (a shared module that belongs to one step; a step that imports another step's modules instead of reading
  its pieces); one brief per folder or cut.
- (a2) The move: one precise brief per folder or cut, naming the modules that move, the imports that change and the expected
  allowlist entries with their reasons. Sonnet workers carry out the briefs, one or two at a time, each committing to the one
  branch. Opus reviews each slice before the next starts and owns the import contract test. About 1-2 days. Starts right after
  FEAT.586 2a+2b (edge_land) lands, with the open bake branches (feat/ways-python, the land shader track's feat/cover-field) told
  first, because every bake path changes.
- (b) Per-piece code keys: Opus writes the key design (each kept piece keyed by its own code closure; the whole-step key deleted
  from window_shared() and its like). One Sonnet worker builds it on a2's branch; Opus reviews. About 1 day.
- a2 and b land together as one package: one cold bake (the move changes every code key once), then one warm bake. No trial
  bakes; one Fable (medium) review of the whole branch before PLEASE LAND.

## Handoff / resume

Updated: 2026-12-10 CET
Commit: none yet (ADR 0314 and this record landed as fd94a5cee6)
Implemented: nothing yet
Validation: none
Next action: (a1) Opus makes the dependency map and folder plan, after the coordinator's pure warm bake of BAKE.109
Blockers / unverified: no bake-code landing before that warm bake; a2 waits for FEAT.586 2a+2b to land

Review fixes (2026-12-10): the final pre-landing review's blockers F1-F5 and SHOULDs S1-S4, S6-S11 fixed on feat/perf91-folders, each with a
test seen failing first; S5 filed as PERF.96. Every recorded release step now runs through `python3 -m bake.shared.step_record ENTRY` (its
record begins before the entry's imports), Python children of a step add to its record, kept states record spans, a copied base piece brings
its code, and the resume check asks the step records. Notes: `<storage>/bake-model/switch/perf91/REVIEW-FIXES.md`; the second release's
acceptance line ("step TAG: kept or reason"): `<storage>/bake-model/switch/perf91/B4-STATE.md`.

## Refresh 2026-12-22

Landed: 512132b39c, 357933bdcd (2026-12-11), used by every release bake since. The handoff ("nothing yet") is older. A bake with nothing changed ran each step in about 1 s (<storage>/packages/win1300-1220/land.log). Reviewed before landing (the record did not say so): five blockers in the last review, answered in REVIEW-FIXES.md, no second verdict (<storage>/bake-model/switch/perf91/FABLE-REVIEW-FINAL.md). Open: the named check (tests/test_step_folders.py).

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
