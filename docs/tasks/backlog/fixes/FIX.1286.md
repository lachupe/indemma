---
id: "FIX.1286"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/test_land_package.py passes (12 tests) covering origin/ normalization, missing branch fail-fast, and resume conflict fail-fast"}
topic_plan: "self"
fast_check: "tests/test_land_package.py"
deep_check: "none (tools-only script fix covered by disposable-repo integration tests in tests/test_land_package.py)"
implementers: ["agy-ea3b"]
landed: "78184d161f58 2026-12-20"
proven: "f9c24b645930 2026-12-20 test_land_package.py"
proof_landing: "78184d161f58 2026-12-20"
stage: "live"
branch: "fix/1286-land-package-no-silent-drop-1219"
stage_note: "Fresh reviewer \u00b7 verify all criteria and regressions \u00b7 tools/ticket_review.py prepare FIX.1286"
---

# FIX.1286 — land_package.sh: normalize origin/ prefix and refuse to continue when a requested resume branch or nonexistent branch fails to merge
## Goal and scope

Request: the user, 2026-12-19, after `bake1219-1300-r5` resumed with `origin/fix/post-bake-1219`, silently dropped it, and wasted a re-run: "Resumed with origin/fix/post-bake-1219 (which land_package.sh dropped), so it was killed (exit 143) and restarted cleanly as r6. Fix that script. No bake drippoing on errors!"
Outcome: `tools/land_package.sh` strips a leading `origin/` or `refs/remotes/origin/` prefix from branch arguments, fails fast before merging or baking when any named branch does not exist on `origin`, when `land_stages.py untrailed` errors unexpectedly (exit != 0, 3), when `git merge` fails without unmerged conflict paths, or when an explicit `--resume` branch conflicts instead of silently dropping it and re-running the bake unchanged.
Constraints: preserve FIX.1189's `untrailed` exit 3 drop behavior (`tests/test_land_package.py`).

Fact and owner: `tools/land_package.sh`.

## Acceptance

- Passing `origin/BRANCH` or `refs/remotes/origin/BRANCH` to `tools/land_package.sh` merges `origin/BRANCH` cleanly instead of looking up `origin/origin/BRANCH`.
- Passing a nonexistent branch fails immediately (non-zero, no `land.sh` / bake run) instead of logging `DROPPED ...: conflicts in ` and continuing.
- A `git merge` failure with no unmerged paths or an unexpected `land_stages.py untrailed` error (exit != 0, 3) fails immediately instead of dropping the branch and baking.
- On `--resume NAME BRANCH...`, if an explicit resume branch fails to merge due to conflicts, `land_package.sh` fails immediately instead of re-running the failed bake without the fix.

## Validation

- `tests/test_land_package.py` (test-only proof, no bake).

## Decisions and evidence

- Evidence: `<storage>/jobs/bake1219-1300-r5.log` (2026-12-19 15:34): `origin/fix/post-bake-1219` failed `untrailed` (exit 1) and `git merge origin/origin/fix/post-bake-1219`, printed `DROPPED origin/fix/post-bake-1219: conflicts in `, and proceeded into `land.sh --gate --bake` unchanged.

## Handoff / resume

Updated: 2026-12-19 23:53 CET (agy-ea3b, track handover)
Commit: `fix/1286-land-package-no-silent-drop-1219` @ `c384ed3bd3` (worktree `../mume3d-fix1286-landpkg`, queued in `land-fix1286`)
Implemented: `tools/land_package.sh` strips `origin/` and `refs/remotes/origin/` prefixes and fails fast before baking on missing refs, unexpected `untrailed` errors (exit != 0, 3), non-conflict merge failures (0 unmerged paths), and `--resume` merge conflicts; 14 integration tests in `tests/test_land_package.py`.
Validation: ADR 0371 independent review passed (`c0af8532b021`); `quick_gate.sh --landing` PASSED (62/62 Python modules, 0 failed); `handover_check.sh` OK; report `03fc69eabadd`.
Next action: remove `../mume3d-fix1286-landpkg` once `land-fix1286` lands.
Blockers / unverified: none (queued in `land-fix1286`).
