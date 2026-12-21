# 0324 — A code set holds the code that ran for its step and decides its output
Status: superseded by 0459
Date: 2026-12-11   Decided by: the user via the coordinator
Tags: bake, store, perf, architecture   Tickets: PERF.91

## The user's words
> "a small map edit costs a small bake"

> "bakes will keep killing us with full rebakes all the time"

> "Every step is SINGLE, every step is RESUMABLE (...) This is a MUST"

The coordinator, 2026-12-11: "The rule stays: code that decides the output counts, nothing else; no correctness hole for speed."

## Context
After PERF.91 (ADR 0314) landed, `python3 -m bake.tools.code_sets --check` on the release's store found 57 problems in 50 steps. The sets were
too wide, so an edit re-ran steps that do not depend on it. On a fixture run of the world bake up to the height windows, every window's set
held 72 files. They included bake/cave_shell/__init__.py and shell_rock.py, the runner's files, and frame_land.py. frame_land.py was there
because world_bake.planes_stage reads one of its values, and planes_stage runs after the windows. Some sets also depended on what the
process had run before: a module imported inside one step's record ran its body's calls in that record only. A memo's first fill carried
its caller's code into every step that later hit the memo. Findings: `<storage>/bake-model/switch/perf91/CODESETS.md`.

## Decision
A step's code set (bake/shared/code_ran.py) holds the code that decides the step's output, and nothing else:
1. **What ran for the step.** Each function that starts or resumes while the step's record is open counts. So do the functions on the
   stack when the record begins (the callers): they decide what an in-process step is handed. A function started under an import is
   import time and does not count. Neither does a function started under the runner (point 3).
2. **The values it read (the import rule).** A file in the set also counts the modules whose values it read. That means only the names
   read by its functions that ran, and by its module body. A name read by a function that did not run counts nothing. So does a name whose
   import did not run in this process. An attribute read through a class counts the class's module.
3. **Not the runner.** bake/folders.json `runner` lists the code that runs, records or stores a step: the store, the record, the
   declaration, the input lists and paths. No set holds a runner file or the code a runner function calls. A step's declared code stops
   at the runner (`manifest.NO_BYTES` is this list).
4. **The same in any order.** A set does not depend on what the process ran before. A memo's fill takes no callers. A forked worker
   closes its own files, and the parent does not close them again.
5. **The declared side.** `manifest.declared_files(name)` lists the files a run of that step or check may record. It is the import graph of
   the row's entries and its `callers` (folders.json rows: the entries that run the step in their own process). It also holds the entry
   file of each step the row stops at, and the kernels native.py compiles. `code_sets --check` fails on a recorded file outside it. Every
   store name finds its row in STEP_CODE or TOOL_CODE, through `manifest.code_row()`.

## Why
The user: "a small map edit costs a small bake". A set wider than the step's code re-runs steps on edits they do not depend on. A set that
depends on what ran before re-runs a step for no edit at all.

## Consequences
- The recorder's change re-keys every step once: the first bake after it is cold. The coordinator packages it with PERF.76 and PERF.77.
- bake/side_pieces/shell_rock.py moves from bake/cave_shell/ to the frame land's folder. The cave shell declares it as a rule it reads
  (ADR 0314).
- A new runner module is added to folders.json `runner` with review. The tests are tests/test_code_ran.py (the record rules) and
  tests/test_code_sets.py (the declared side).
- Refines ADR 0314 point 4 (pieces keyed by the code they ran); supersedes nothing.

## Sources
PERF.91; ADR 0314; bake/shared/code_ran.py; bake/tools/code_sets.py; bake/folders.json; the coordinator's messages, 2026-12-11.
