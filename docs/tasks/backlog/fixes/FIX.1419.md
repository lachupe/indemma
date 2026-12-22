---
id: "FIX.1419"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Bake"
verification: {"test": "test_godot_reach.py, test_landing_kind.py"}
topic_plan: "self"
fast_check: "tests.test_godot_reach, tests.test_landing_kind"
deep_check: "none: no step wakes"
stage: "in-progress"
branch: "tmp/bake-next-1222"
worktree: "mume3d-bakeslow"
assignment: {"session": "2745cdd2-aab8-5221-8987-7075e448bfa1", "name": "Bake", "machine": "archalpha", "worktree": "mume3d-bakeslow", "branch": "tmp/bake-next-1222", "started": "2026-12-22T04:28:22Z"}
implementers: ["2745cdd2-aab8-5221-8987-7075e448bfa1", "Bake"]
review: {"reviewer": "Fresh reader of the four tickets, 2026-12-22", "day": "2026-12-22", "sha": "eaf3b2be12", "verdict": "land", "check": ["test_godot_reach.py", "test_landing_kind.py"], "source": "<storage>/bake-review-1221/checks/review/REVIEW-FOUR.md", "topic": {}, "recorded_by": "2745cdd2-aab8-5221-8987-7075e448bfa1"}
requests: []
dropped_requests: ["PERF.179"]
---

# FIX.1419 — The landing kind calls a shader change runtime code only, but the bake's far step wakes on it: the Godot reach never follows shaders or their includes
## Goal and scope

Request: found by the Shaders track's review of PERF.179 (2026-12-22, <storage>/topics/shaders-1221/179-review-r1.md, finding 1).
The Bake session had said that a change of src/shared/world/shaders/land_vertex.gdshaderinc wakes step 8f (far_levels), while
`tools/landing_kind.py` called the same branch "runtime code only, no bake input".
Outcome: the landing kind and the bake's own code keys agree. A change to any file in a step's code key (its Python, its Godot
scripts, and the shaders and includes of `shader_reach` in bake/folders.json) makes the landing a bake landing.
Cause: `bake_inputs.godot_reach()` (bake/shared/manifest.py, `godot_reach`) follows only .gd/.c/.tscn/.tres loads
(`_GD_LOAD`, `_GD_RES`), so it never reaches a shader or its `#include`s. Step 8f's code key does: `STEP_CODE` adds
`shader_reach()` of folders.json's `far_levels.shader_reach` (manifest.py, the loop after `shader_reach`). `kind_of_path()`
therefore answers "not" for land_vertex.gdshaderinc, and landing_kind.py labels the branch runtime.
Risk: the coordinator lands a shader change as runtime; the next bake then redraws all 678 far tiles unplanned (8-10 min), or a
release ships far tiles drawn by old shader code.
Constraints: one owner of "which paths can change a bake" (the code keys); the landing kind reads it, never a second list.

Fact and owner: `tools/facts.py who bake_inputs` (none yet: no row names godot_reach or landing_kind; new row with the fix).

## Acceptance

- `tools/landing_kind.py` on a branch that changes only land_vertex.gdshaderinc (PERF.179's cut 1) says the bake wakes.
- A test: every path in any `STEP_CODE[...].godot` (shader reach included) is a bake or Godot path to `kind_of_path()`.

## Validation

Fast: `tests.test_godot_reach`, `tests.test_landing_kind`: both fail on the old list (the landing test said 'runtime code only', the reach missed 29 shader files)
and pass on be73a09162. Test-only checks: `tests/test_godot_reach.py`, `tests/test_landing_kind.py`. No bake needed: no step's code key changes.

## Decisions and evidence

- 2026-12-22: cause read by the PERF.179 reviewer and checked by the Shaders track in bake/shared/manifest.py and
  bake/bake_inputs.py on main 9bb3d5e71c. Filed by the Shaders track for the Bake session; PERF.179 itself lands as a
  bake-waking landing whatever this tool says.

## Handoff / resume

Updated: 2026-12-22
Commit: be73a09162 on tmp/bake-next-1222 (the candidate of the 13:00 bake)
Next action: one fresh review, then it lands inside the Bake session's merged branch.
Blockers / unverified: none

## Cause (Bake session, 2026-12-22)

manifest.GODOT_CODE names the three Godot entry scripts by hand, beside STEP_CODE, which holds each step's scripts and the shader with its includes. godot_reach(), kind_of_path(), tools/gate_auto.py and tools/landing_kind.py read the hand-kept list. bake.needs compares the recorded code and does see the shader. Fix: godot_reach() reads STEP_CODE's rows and GODOT_CODE goes, with its readers (tools/reach_census.py and seven tests). Rule 4.4 of docs/contracts/bake-rules.md; the branch takes its line out of part 10.

## Independent review 2026-12-22 · eaf3b2be12 · Fresh reader of the four tickets, 2026-12-22

- reviewer: Fresh reader of the four tickets, 2026-12-22
- day: 2026-12-22
- sha: eaf3b2be12
- verdict: land
- check: test_godot_reach.py, test_landing_kind.py
- source: <storage>/bake-review-1221/checks/review/REVIEW-FOUR.md
- recorded_by: 2745cdd2-aab8-5221-8987-7075e448bfa1

## Request link 2026-12-22

PERF.179 is only quoted: its branch showed the fault; FIX.1419 answers no request with a camera (requests none. dropped PERF.179, which held camera unclear: the text of PERF.179 names FIX.1415; say whose request it is with task_index.py set PERF.179 --request=ID, or --drop-request=ID --note=WHY where it is only quoted)
