---
id: "FIX.291"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.291"
owner: "unassigned"
closed: "2026-10-29"
---

# FIX.291 — A planes tile that fails fails the bake; verify reports the tiles

## Closing evidence

Closed 2026-10-29 as done: d92d4d808 is on main. Triage 2026-10-29 (critic-tickets TS-5).

## Goal and scope

The coordinator, 2026-10-25: "a planes tile that fails (exception) must fail the bake (world_bake.py exits non-zero and release.sh
stops at that stage, naming the tiles and the error), never keep the old land silently; and --verify reports the tiles' status if the
run records it." Reason: the 2026-10-25 combined trial (FIX.271's branch merged): 13 tiles of the planes stage raised a KeyError
(T000, T008, T009, T014, T036, T041-T043, T046, T047, T050, T056, T057), kept the land they had, the bake went on, and the release's
verify passed over land those tiles never solved (one of its checks, the natural faces on cell lines at [364,-140], passed only because
T036 had not run).

Owned: bake/planes_guard.py, tools/world_bake.py (planes_stage()), bake/verify.py (verify_planes_tiles()),
tests/test_planes_guard.py.

## Acceptance

- A planes stage with any failed tile stops world_bake.py with a non-zero exit naming each tile, its cells and its error; release.sh's
  `step` stops at that step (5, the land bake, or 7, the world bake) and prints the end of its log.
- `world_bake.py --verify` fails while planes_faces.json records a failed tile ("planes tiles: N solved, M failed"); nothing where the
  run kept no record.

## Validation

`python3 -m pytest tests/test_planes_guard.py` (4 pass); tools/quick_gate.sh (python modules). Not run on a bake.

## Handoff / resume

Updated: 2026-10-25 (CEST)
Commit: fix/planes-tile-guard
Implemented: bake/planes_guard.failures() and tiles_status(); world_bake.planes_stage() exits on failures; verify_planes_tiles().
Validation: unit tests, quick gate.
Next action: land; the next release bake shows the guard's line.
Blockers / unverified: none.
Proposed TODO / changelog text: FIX.291: a planes tile that fails stops the bake and the verify (it kept its old land silently).
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; landed with commits (TS-5, critic upheld)
