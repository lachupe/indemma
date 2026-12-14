# 0355 — A release step's freshness counts only the code it ran
Status: accepted; superseded in part by [0357](0357-import-and-memo-inputs-use-a-records-data-channel.md) (imported data belongs to the data channel; import contracts and record format amended)
Date: 2026-12-14   Decided by: the user via the coordinator
Tags: bake, perf, architecture   Tickets: PERF.91

## The user's words
> "make code unreachable by default"

## Context
A release step's `done.json` and the release's NEEDS BAKE answer held the static import graph of the step's entries. A shared module
sat in many steps' keys (found_layer.py in 15, world_surface.py in 10, land_layout.py in 9), so one edit re-ran most of a 60-minute
bake, though bake/shared/step_record.py already recorded the code each step ran (bake/shared/code_ran.py, ADR 0314, ADR 0324).

## Decision
- A release step's freshness key is the record of the code it ran, per file: the files whose code ran in its process, its forked
  workers, its memo fills, the Python children it started through the launcher, the values that code read (the import rule) and the
  entry's main guard, with an interpreter unit (the Python and numpy versions). A file the step imported and never ran code from does
  not count. `done.json` holds it as `code` and `"format": 2`; another format runs the step.
- What no run records stays static (`static`): a Godot step's script reach with the engine and the shaders' includes, the step's named
  files and its rows' data files.
- Every `data/` and `assets/` file the step's record says it read is checked by its bytes, declared or not.
- NEEDS BAKE reads the same record: step 9 copies every earlier step's `code`, `static` and `reads` into `manifest.json`, and
  bake/needs.py checks each with the same function as the step's `done.json` (bake/step_folders.py `ran_moved()`). A step without a
  record is new.
- The interpreter unit counts for step freshness on the machine that bakes (its `done.json`), and NEEDS BAKE leaves it out: NEEDS BAKE is
  asked on the edit machine and in landings, which run another Python and numpy build than the test machine that bakes, so counting it
  would report a bake on every ask. A Python or numpy change on the baking machine reruns the steps at its next bake.

- The record is sound only while the bake's code keeps the import contracts, each a ratchet at 0 in tests/test_bake_import_contracts.py:
  (a) no module body mutates another project module at import; (b) no module is read by a computed name; (c) every Python process a step
  starts goes through bake/shared/step_record.py `command()`; (d) a module value comes only from an import binding or the module's own
  self (no module aliases, no functions returning modules, no modules in containers or attributes). The record follows import bindings
  and attribute reads on them; a form these contracts forbid is not followed (tests/test_code_ran.py pins two as expected misses).

## Why
The user's word above: code a step never ran is not its code. The coordinator's rule stands (ADR 0324): code that decides the output
counts, nothing else; no correctness hole for speed.

## Consequences
- Phase A is per file: an edit of a function that did not run, in a file that did, still runs the step. Per function is later work.
- The first bake after this runs every step's outer process once (no `done.json` of format 2, no record in the manifest); the store
  still reuses every piece whose inputs did not change. NEEDS BAKE answers "new" for every step until that bake; the pending list
  (data/world/bake_pending.json) names steps by row and no longer matches.
- Reads of project files outside `data/` and `assets/` are still kept only by declaration (`Code.files`, rows' data).
- Known limit: an import of a name declared `nonlocal` still binds in the importing function's scope, so a sibling closure that reads it
  can miss its source. No code the release runs does this today; a new use must first be handled in bake/shared/code_ran.py `_bindings()`.

## Sources
bake/step_folders.py (`static_sums()`, `ran_moved()`, `why_not()`), bake/shared/step_record.py, bake/shared/code_ran.py, bake/needs.py,
bake/bake_inputs.py `write_release()`, tests/test_step_ran_keys.py.
