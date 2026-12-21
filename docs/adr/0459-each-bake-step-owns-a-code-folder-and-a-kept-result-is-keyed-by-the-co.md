# 0459 — Each bake step owns a code folder, and a kept result is keyed by the code that ran for it
Status: accepted
Date: 2026-12-21   Decided by: the user (source decisions 2026-12-10 to 2026-12-15, relayed)
Tags: bake, store, perf, architecture   Tickets: PERF.91, PERF.79, FEAT.586

Note: Accepted (merges three accepted decisions; no new rule); data in the keys: ADR 0460.

## Evidence
- 2026-12-10: "make sure we split the files used in bake further down? Like bake/src/step01/... subfolders with code only used in this
  step?"; "Folders should help ensure structure is followed - that noone imports files, at least without consideration, from the
  subfolder of this exact bake step. (...) And yes, then the more detailed key solution on top" (0314)
- "a small map edit costs a small bake" (0324); "make code unreachable by default" (0355)

## Decision
**Folders** (from 0314)
1. One folder per step, or per piece kind where a step makes several, plus one small shared folder. A module lives in a step's folder
   when only that step imports it; shared code only one step needs moves there.
2. A contract test forbids importing from another step's folder. The only exception is an allowlist entry naming the import and why it is
   needed. It is reviewed like code, and the list ratchets down, never up without that review.
3. A step reaches another step's results through the piece store, never through its modules. Steps share a rule or a piece of maths
   only where the dependency is real, declared with its reason. (0314, 0328)
4. Each kept piece (window, tile, side, frame) is keyed by the code it used, with C and C++ kernels by their sums, never by its step's whole
   graph.

**The code set** (`bake/shared/code_ran.py`; from 0324)
5. Code that decides the output counts, nothing else; no correctness hole for speed.
6. Each function that starts or resumes while the step's record is open counts, and so do the functions on the stack when the record
   begins (the callers). A function started under an import or by the runner for its own work does not (8).
7. The import rule: a file in the set also counts the modules whose values it read, meaning only the names read by its functions that
   ran and by its module body. A name read by a function that did not run, or whose import did not run in this process, counts nothing. An
   attribute read through a class counts the class's module.
8. No set holds a runner file (bake/folders.json `runner`: the code that runs, records or stores a step) or what the runner calls for
   itself. The calculation and its executed dependencies count, helpers called through the runner included (0362; `runner.dispatch` names
   the module that invokes calculations). A step's declared code stops at the runner. A new runner module is added to the list with review.
9. A set does not depend on what the process ran before. A memo's fill takes no callers. A forked worker closes its own files, and the
   parent does not close them again.
10. `manifest.declared_files(name)` lists the files a run may record: the import graph of the row's entries and `callers`, the entry file
    of each step the row stops at, and the kernels native.py compiles. `code_sets --check` fails on a recorded file outside it. Every
    store name finds its row in STEP_CODE or TOOL_CODE through `manifest.code_row()`.
11. A calculation whose inputs are already fully keyed may stop recording callers at its own entry file. (from 0362)

**A release step's freshness** (from 0355)
12. It is the record of the code the step ran, per file: its process, forked workers, memo fills, the Python children started through the
    launcher, the import rule and the entry's main guard, with an interpreter unit (the Python and numpy versions). A file imported but
    never run does not count.
13. What no run records stays `static`: a Godot step's script reach with the engine and the shaders' includes, the step's named files.
14. NEEDS BAKE reads the same record: step 9 copies every earlier step's record into `manifest.json`, and `bake/needs.py` checks each
    with `ran_moved()`, the function `done.json` uses. A step without a record is new.
15. The interpreter unit counts on the machine that bakes; NEEDS BAKE leaves it out, since edit machines run another build.

**Import contracts**, ratchets at 0 in `tests/test_bake_import_contracts.py` (from 0355)
16. (a) No module body mutates another project module at import. (b) No module is read by a computed name. (c) Every Python process a step
    starts goes through `bake/shared/step_record.py command()`. (d) A module value comes only from an import binding or the module's own
    self: no aliases, no functions returning modules, no modules in containers or attributes. A fifth, `ImportReads`: ADR 0460.

## Why
A set wider than the step's code re-runs steps on edits they do not depend on; one that depends on what ran before re-runs a step for no
edit at all.

## Consequences
- Per file today: an edit of a function that did not run, in a file that did, still runs the step.
- Reads of project files outside `data/` and `assets/` are kept only by declaration (`Code.files`, rows' data).
- Known limit: an import of a name declared `nonlocal` can miss its source for a sibling closure. Handle a new use in `code_ran.py`
  `_bindings()` first.

## Replaces
- 0314: carried in 1-4. Dropped: the import counts of the day; the move's one cold bake.
- 0324: carried in 5-10, its point 3 as 0362 narrowed it (8). Dropped: the move of shell_rock.py (done).
- 0355: carried in 12-16. Dropped: imported data values in the code key, the blanket byte check of data and record format 2 (0357).

## Sources
ADRs 0314, 0324, 0328, 0355, 0357, 0362; `bake/shared/manifest.py`, `bake/tools/code_sets.py`; `tests/test_code_ran.py`,
`tests/test_code_sets.py`, `tests/test_step_ran_keys.py`.
