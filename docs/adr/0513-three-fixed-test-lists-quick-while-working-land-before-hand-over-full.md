# 0513 — Three fixed test lists: quick while working, land before hand-over, full at night
Status: accepted
Date: merged 2026-12-21; decisions 2026-10-24 to 2026-12-19   Decided by: the user (0290: the two coordinators; 0378's selection: Codex)
Tags: tests, landing, verifier, process   Tickets: PERF.119, FIX.981, FIX.1210

## Evidence
> I thought we want fixed tests lists - for quick, land and full map tests. (2026-12-19, 0436)
> Yes (2026-12-17, 0409: whether every branch runs the landing selection once before it is handed over)
> 1 Land or merge asap, ignore red, fix them later. (2026-12-07, 0285)
> Why are you running verifier run midday? (2026-11-11, 0025)

## Context
A computed selection pulled in 200-713 of 783 Python modules per gate (0436). In one night 4 of 12 failed packages were a
branch's own reds that first ran inside a package, and each failed every branch in it (0409). A midday verifier run held the
test machine for 35 minutes (0025).

## Decision
**The lists** (`tools/gate_lists.py`, plus edited tests and `--add-test`; from 0436)

| List | File | When | Target |
|---|---|---|---|
| Quick | `tests/quick_tests.txt` | worker feedback, `tools/quick_gate.sh` | at most 60 s |
| Land | `tests/land_tests.txt` plus the quick list | hand-over and landing gate, `tools/quick_gate.sh --landing`, `tools/land.sh --gate` | about 1-3 min |
| Full / map | `tests/tiers.txt` plus `python_unittests` | the verifier, `tools/verifier.sh` | none |

- Quick holds scoped short Python and Godot checks. Python modules marked `# reads: world` or `# runs: godot` wait for the landing (from 0436).
- Land adds scoped contract, architecture and overlay checks, changed map smokes and edited `tests/test_*.py` (from 0436).
- A new contract test joins the quick or the land list explicitly. `python3 tools/gate_lists.py --check` validates syntax,
  scopes, duplicates, headers and tiers (from 0436).
- There is no computed Python selection. `tools/pick_tests.py` keeps Godot coverage, dependency recording and the import
  closure `tests/test_release_sparse_checkouts.py` needs (from 0436).

**Who runs what**
- The plain gate is the feedback loop while working. Before PLEASE LAND the owner runs `tools/quick_gate.sh --landing` once on
  the branch tip, never repeated or re-merged between rounds. A branch that wakes the side steps also runs the side
  preflight (from 0409).
- Overlap independent work. A timeout is never a pass. Report actual wall time and slot waits. Timing tunes the selection and
  is never an assertion. Worker evidence authorizes hand-over only. Add a relevant smoke with `--add-test` (from 0378).
- The merged landing keeps the integration checks and the input and world phases around the bake (from 0378).
- The full verifier runs overnight or when the user asks, never midday on an agent's own reading. A hand-over note is not the
  user's ask (from 0025).

**Reds main already has** (`tools/gate_results.py accept`, the one rule)
- A red gate still lands when all of these hold (from 0285): it failed on test reds alone (no JSON, syntax, gdlint, .uid or
  Python module check failed), main's stored result is known, no red is new, every red is one main's result has, the tree was
  clean, and the record is this gate's, written after it started.
- Each accepted red is named on its own line in the landing log, every time: `ACCEPTED shared red: <test> (main <sha>)`. No
  check is excluded and no gate record is edited by hand. Anything else stops the landing with the reason (exit 1, or 5 for a
  `--no-tests` record). A Python module's red is never
  shared (from 0285).
- A red is shared only when its failing checks are main's, not merely the same test name. A test red on main for other
  checks stops the landing, and the line names both sets. A main result stored without checks is compared by name until the
  next is stored (from 0290).

## Why
A distant regression can surface later in the verifier; that is the accepted price of a short gate (0378). Main's own red is
not the branch's to fix before landing, and naming it keeps it in sight (0285).

## Consequences
Bakes stay with the coordinator (0140, now ADR 0515). Proposal 0450 would change where tests are declared and run.
Commands: docs/manual/tests-and-gates.md.

## Replaces
- 0025: carried, except "Daytime landings get the quick gate and uncached python tests": replaced by the land list (0436).
- 0285, 0290: carried. Dropped: how a gate record written before 2026-12-07 is read.
- 0378: carried as marked. Dropped, replaced by the fixed lists of 0436: "Select direct checks", expanding an uncertain
  comparison, and the split of checks for numeric prop transforms.
- 0409: carried, except its "6-7 minutes per branch" and the older selection: replaced by the land list (0436).
- 0436: carried. Dropped as finished work: the list of deleted files.

## Sources
ADRs 0025, 0285, 0290, 0378, 0409, 0436.
