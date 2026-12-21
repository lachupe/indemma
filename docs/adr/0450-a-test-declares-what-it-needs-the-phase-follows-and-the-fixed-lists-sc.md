# 0450 — A test declares what it needs, the phase follows, and the fixed lists schedule it
Status: proposed
Date: 2026-12-21   Decided by: the test review session, on the user's order below; the user may overrule   Revises in part: 0436
Tags: process, tests, bake

## The user's words
> Orga for tests: prebake, bake, postbake
> quick, normal, map, verifier
> Which tests belong where?
> How to save time?
> Optimize, retire, find uncovered places

## Context
1,602 tests stood in four orders at once: headers, tier list, fixed lists and a guess from the source text. Tests of files the bake had written
ran after the bake, as tests, though no code of the branch was in question. 96 Python modules said they needed the baked world, twelve of them did not.
The modules of `tests/python_on_demand.txt` had run nowhere since ADR 0436 removed the picker that chose them.

## Decision
1. **A test declares only what it needs.** Godot: the tier on line 1, `# world: readonly` on line 2. Python: `# reads: world`, `# runs: godot`,
   `# preflight: change-only`. No header says when a test runs. `tools/tiers.py --check` refuses a `map` test that opens no map, and
   `tests/test_preflight.py` a module that waits for a baked world it never names.
2. **The phase follows from the need.**
   - *Prebake*: every Python module that needs no baked world runs before a bake (`tools/preflight.py modules --bake`).
   - *Bake*: a rule about what the bake wrote is a check of the bake (`bake/verification/`), judged as early as its files are final: the land at step
     7y, the rest at step 10. Its test keeps made-up red and green cases and runs before the bake. The row of a new check goes to
     `data/verify_bands.json`, which no baking step reads.
   - *Postbake*: only what asks whether the game reads and draws the baked world: Godot tests, on one shared read-only world where they change nothing.
3. **The user's four names are the schedule**, as in ADR 0436: quick = `tests/quick_tests.txt`; normal = the land list and the fast tier; map = the
   map tier; verifier = everything, at night.
4. **No Python module is left out of the night suite.** A script's own slow test joins the land list under a narrow scope (`slot`, `landing`,
   `gates`, `hand`).
5. **A client test uses the small made-up world** (`tests/small_world.gd`) unless its rule is about the real map.

## Consequences
`tests/python_on_demand.txt` is gone. A red of a baked file now stops the bake and not the gate after it. A new check has to choose its stage.
Still open: FEAT.708 (rehearsal bake), FEAT.709 (check stages for rooms and pieces, and the game reading a release before it is placed), FEAT.710
(this tree's checks on the shipped world before a bake), FEAT.711 (every window at three sizes).
