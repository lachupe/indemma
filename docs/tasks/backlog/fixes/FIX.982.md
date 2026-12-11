---
id: "FIX.982"
kind: "fix"
status: "open"
priority: "P3"
area: "bake"
renamed_from: []
owner: "unassigned"
stage: "gate"
branch: "fix/982-codex"
stage_note: "Gate regressions addressed in fix/982-codex. The worktree index is read-only. Full release warm verification remains."
---

# FIX.982 — The story cache never keeps shifts: every pass forks its window workers and a fork is marked unseen
## Goal and scope

Bake speed. bake/story_cache.py registers os.register_at_fork(before=_note_fork) (line 104), and _note_fork marks the running record
"forked a worker" as unseen; every land-bake pass forks its height-window workers, so record.unseen is never empty and keep (line 411)
logs "a pass forked a worker and read the land back, whose code the record does not see: nothing kept". No bake ever keeps the
passes' shifts, so both trial passes (trial-a, trial-b) run in every bake, warm or cold. A warm no-change bake of main 69554459bb
(<storage>/bake-model/switch/BAKE-CLOCKS-nochange1207.md) logged "story cache: no shifts kept under this key" in both runs.

Owned paths: bake/story_cache.py, tools/world_bake.py (the passes' fork).

Fact and owner: `bake.solve_runtime_identity`, owned by `bake/shared/solve_runtime.py:capture`.

## Acceptance

- A fork whose child's code the record does see (the window workers run code under the recorded root) no longer marks the record
  unseen; a record is still not kept where a pass runs code the record cannot see.
- A second identical bake reads the passes' shifts back and runs no trial pass.

## Validation

A rule test in tests/ for the fork case; the step-5 log of the second of two identical bakes says the shifts were read back.

## Decisions and evidence

- 2026-12-07, the Bake reshaping coordinator through the laptop coordinator: file as P3, bake speed/safety (the warm read-back
  worker's finding, fix/warm-read-back).

## Handoff / resume

Updated 2026-12-11. The fork-recording commit is `731ea6aaa0` and the review commit is `1a229c872e`.
The gate fixes remain in the worktree because Git refused the index lock.

The review applies the dependency rules of ADR 0291 and ADR 0314. A result can be kept when its inputs and the code
and data it used are covered by the key. Uncertain observations make the result ineligible.

- B1. The story key, the trials and the window keys take the same normalized landforms. Direct reads of undeclared
  scratch data, including fixture data with an extension suffix, join the fingerprint.
- B2. Story, window and Arda keys share the installed runtime identity. An unresolved runtime, foreign call or
  repository kernel makes the result unseen. A story pass that reads a retained relief area with an unresolved
  runtime also becomes unseen.
- B3. Worker frames carry the source stamps the workers observed. Conflicting or changed stamps invalidate the code
  map, which is the sole source of code hashes for story publication.
- B4. The shifts, key parts and mandatory read fingerprint are published in one atomic entry. An empty fingerprint
  is explicit.
- B5. Worker import closure checks inherited value owners against the recorded roots and resolved runtime. An
  outside owner without keyed identity makes the result unseen.
- B6. Code and data frames are checked for length and integrity. Each managed future acknowledges the inherited
  reports. Missing or malformed reports and unmanaged child execution make the result unseen.

Checkout discovery is resolved before recording and shared between path lookups. The land entry point prepares the story
and mountain kernels before recording and forking. The runtime key includes each selected backend and the mapped native
binary's digest. Calls to a prepared kernel are attributed to its recorded symbols. Other subprocesses and foreign calls
still make a pass ineligible.

Read fingerprints resolve handed paths against the current run. Output destinations are declared before copy helpers probe
them, and story shift directories are recorded as outputs. Worker reports still retain undeclared scratch reads in strict
recordings.

The warm replay fixture skipped both trial passes on its second run and reused the saved height windows. All 59
requested Python files ran serially with temporary storage and no failures. Six tracing checks skipped without
`strace`, and the hand-receipts check skipped without the package's baked receipts.

The step-5 warm release proof remains pending.
