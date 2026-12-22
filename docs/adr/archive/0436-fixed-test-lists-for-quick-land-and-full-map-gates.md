# 0436 — Fixed test lists for quick, land and full map gates
Status: superseded by 0513
Date: 2026-12-19   Decided by: the user   Revises in part: 0378, 0409
Tags: process, tests, landing

## The user's words
> I thought we want fixed tests lists - for quick, land and full map tests.
> I want this solved now, not filed a ticket

## Context
Under ADR 0378 and ADR 0409, `tools/quick_gate.sh` delegated Python test selection to `tools/pick_tests.py --python-modules`, which computed an unbounded transitive closure over imports (including lazy function-local imports inside `__init__.py`), string-path subprocess calls, and AST directory walks (`tools/pick_walks.py`). Shared hubs (`bake/shared/paths.py` -> `code_ran.py` -> `manifest.py` -> `overlay_defaults.py` and `godot_slot.sh` / `status.py` bridges) collapsed the graph into one component of 200-713 of the 783 Python modules per gate. Ten concurrent `quick_gate.sh` runs saturated the 3-slot `gate-tokens` queue with 30-53 min waits.

## Decision
Gate selection uses three explicit, fixed lists managed by `tools/gate_lists.py`, plus edited tests and `--add-test`:

1. **Quick (`tests/quick_tests.txt`):** worker feedback (`tools/quick_gate.sh`, target <= 60 s). Scoped short Python and Godot checks; `# reads: world` and `# runs: godot` modules wait for landing.
2. **Land (`tests/land_tests.txt`, plus `tests/quick_tests.txt`):** hand-over and landing gate (`tools/quick_gate.sh --landing`, `tools/land.sh --gate`, target ~1-3 min). Includes scoped contract checks, architecture and overlay checks, changed map smokes, and edited `tests/test_*.py`.
3. **Full / map (`tests/tiers.txt` + `python_unittests`):** background verifier (`tools/verifier.sh`, overnight or when requested, ADR 0025).

The dynamic `PythonGraph`, `tools/pick_walks.py`, `tests/landing_python.txt`, `tests/test_pick_tests.py`, `tests/test_pick_walks.py`, and `pick_tests.py --python-modules` are deleted. `tools/pick_tests.py` keeps only Godot coverage/index, strace dependency recording, and the minimal `python_import_closure` needed by `tests/test_release_sparse_checkouts.py`.

## Consequences
Revises in part ADR 0378 (removes dynamic Python picker) and ADR 0409 (replaces unbounded transitive landing selection with the fixed `tests/land_tests.txt` list). New contract tests join `tests/quick_tests.txt` or `tests/land_tests.txt` explicitly; `python3 tools/gate_lists.py --check` validates syntax, scopes, duplicates, headers, and tiers.
