---
id: "PERF.80"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.80 — A package resume re-runs only what its fix touched, not preflight and the whole gate
## Goal and scope

The user, 2026-12-09: "Why it still takes so long? I thought we can just re-test 4 tests and land it?"

Package huntbake failed five times on small reds (a compile error, four tests, one path in the verify, a file over the store's
size limit). Every `tools/land_package.sh --resume` replayed the publish and found steps, the preflight probes (about 6 min)
and the whole quick gate (7.5 to 14 min) before reaching the point that had failed, although each fix touched one to five
files. The gate's Godot tests also waited for memory slots beside other sessions' gates.

Wanted: a resume that runs what its fix commits can have changed: the tests chosen from the fix's files (the gate already
picks tests by file for workers), the probes whose inputs moved, and then the failed phase; the full gate once per package
tree, not once per resume. And a pre-check before a package starts: the full gate on the merged tree, so reds surface in one
pass instead of one per resume.

Owned paths: `tools/land_package.sh`, `tools/land.sh`, `tools/preflight.py`, `tools/quick_gate.sh` (landing tools: lands alone, between packages).

Fact and owner: none new.

## Acceptance

- A resume after a fix to one test file runs that test and the failed phase; the log says what it skipped and why.
- A package's first attempt runs the full gate on the merged tree before any bake, as today.
- Nothing lands on a tree whose full gate never passed: the last gate that passed and the files changed since are recorded in the package folder.

## Validation

The landing tools' Python and shell tests; one dry package on a scratch branch with a planted red and its fix.

## Decisions and evidence

Evidence: `<storage>/packages/huntbake/` (land.attempt-1..3.log, land.log, steps.log) and the job logs package-huntbake-r1..r4, 2026-12-09. Second finding from the same package for the same owner: the side probe lays the new side stage on the old release's edge table and cannot judge a package that replaces the edge step (it was held as a warning by hand).

## Handoff / resume

Updated: 2026-12-09
Commit: none
Implemented: nothing
Validation: none
Next action: design the resume rule with the Tools session
Blockers / unverified: none

2026-12-17 audit: still open; land_package.sh --resume skips phases done in an earlier attempt (run_phase/phase_done) but there is no PERF.80 commit and no resume that picks tests from the fix files or records the last passing gate; unverified beyond reading the script.
