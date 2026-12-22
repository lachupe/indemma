---
id: "FIX.306"
kind: "fix"
status: "done"
priority: "P2"
area: "tests"
legacy_id: "FIX.306"
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.306 — TEST.1: one Python test runner and a picker that reaches tests by imports, not words
## Goal and scope

Draft TEST.1 of the 2026-10-28 review (umbrella FEAT.134; `indemma-knowledge/proposals/review-2026-10-28/tests/tickets.md`).
The gate ran its Python modules in one serial `python3 -m unittest` under one 300 s timeout (166 s for a bake change, 90
modules) while `tests/run_all.sh` had a second, parallel runner. `tools/pick_tests.py` picked by whole-word stem
matches: `bake/hand.py` picked 90 modules, `selfcheck.py` and `area_solve.py` missed `test_world_bake`, data files
picked by substring.

Done on `fix/test1-python-runner` (b7aab0d63):
- `tools/py_tests.sh`, the one runner: a process per module, `PYTHON_JOBS` from machine.conf (new key in
  `tools/machine.sh`, default 6), slowest first, a timeout per module, durations merged into `python-durations`.
  `run_all.sh` and `quick_gate.sh` call it once each; a failure prints the failed modules' own logs.
- `pick_tests.PythonGraph`: reach by ast imports (incl. `importlib.import_module`), run or loaded script paths, shell
  scripts' runs, transitively; data and doc files by written (joined) paths and `# guards:` lines (several globs; a bad
  line fails the picker and the gate). The word match is deleted; scripts no test reaches are named on stderr (110 of
  278 tool `.py` files today). `--python-modules --explain` says why.
- Contract tests: `tests/test_pick_tests.py` (an import chain a word match misses, words pick nothing, joined data
  paths, script runs, guards) and `tests/test_quick_gate.py` (one unittest process per picked module, one runner call
  site each, a bad guard fails the gate).
- Measured on the same change (hand.py + sides_hand.json, PYTHON_JOBS=6): 166 s -> 69 s; the whole suite 75 s in parallel.

## Acceptance

Remaining:
- (a) Split `test_quick_gate` by class (one scratch repo a class, file-based waits instead of sleeps), the same for
  `test_godot_slot`; `test_place_by_hand` with an injectable key resolver and its real Godot run as a slotted map-tier
  smoke. Target: no module above 30 s (today ~70 s and ~32 s), the gate's Python step then about 30 s.
- (b) Decide whether `world_bake.py` keeps re-exporting `bake/*`: while it does, a bake file honestly reaches about
  50 modules, so "fewer than 20" needs that refactor (ARCH.11), not a picker rule.
- (c) Recorded `test-deps` into data-file picking when TEST.12 lands.

## Validation

`tests/run_all.sh python_unittests` 103 modules green in 75 s; `tools/quick_gate.sh` PASSED (Python 11 modules, 72 s).

## Decisions and evidence

Review's tests slice and refuter; re-checked on main 2faa5cee4.

## Handoff / resume

Updated: 2026-10-28 CET
Commit: fix/test1-python-runner
Implemented: the runner, the picker, contract tests
Validation: as above
Next action: (a), the module splits
Blockers / unverified: (b) is ARCH.11's decision
Proposed TODO / changelog text: TEST.1: one Python runner in parallel for the gate and the tiers (gate Python step 166 s -> 69 s); tests picked by imports and written paths, not words

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: tools/py_tests.sh exists (runner+PYTHON_JOBS landed); remaining (a) test splits unchecked
