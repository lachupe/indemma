---
id: "PERF.91"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.91 — Bake code in per-step folders, pieces keyed by the code they ran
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

Python suite plus the new contract test; tools/quick_gate.sh plain; handover_check. Lands alone with one cold bake (the move changes
every code key once) and one warm bake.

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

- (a1) Dependency map and folder plan: one Opus worker (high), about half a day, with a Fable adviser (medium) on the folder plan
  only. Output: the map of who imports what, the folders, the cuts (a shared module that belongs to one step; a step that reads
  another step's modules instead of its pieces), written to a note before any move.
- (a2) The move, the cuts and the contract test: one Opus worker, about 1-2 days. Done in one sweep right after FEAT.586 2a+2b
  (edge_land) lands, with the open bake branches (feat/ways-python, the land shader track's feat/cover-field) told first, because
  every bake path changes.
- (b) Per-piece code keys: one Opus worker, about 1 day, on (a2)'s branch. a2 and b land together in one package: one cold bake.
- At most one worker at a time; no trial bakes (careful review instead, Fable medium at the end).

## Handoff / resume

Updated: 2026-12-10 CET
Commit: feat/bake-step-folders (this record and ADR 0314)
Implemented: nothing yet
Validation: none
Next action: (a1) dependency map and folder plan, after the pure warm bake of PERF.79 and after FEAT.586 2a+2b lands
Blockers / unverified: no bake-code landing before the coordinator's pure warm bake of PERF.79
