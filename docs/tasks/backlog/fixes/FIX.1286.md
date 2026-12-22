---
id: "FIX.1286"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/test_land_package.py passes (12 tests) covering origin/ normalization, missing branch fail-fast, and resume conflict fail-fast"}
topic_plan: "self"
fast_check: "tests/test_land_package.py"
deep_check: "none (tools-only script fix covered by disposable-repo integration tests in tests/test_land_package.py)"
landed: "78184d161f58 2026-12-20"
proven: "f9c24b645930 2026-12-20 test_land_package.py"
proof_landing: "78184d161f58 2026-12-20"
implementers: ["agy-ea3b"]
review: {"reviewer": "Orga reviewer subsession 2026-12-22 (Claude)", "model": "claude-opus-5-6", "day": "2026-12-22", "sha": "da187905b6", "verdict": "land", "check": ["test_land_package.py"], "source": "<storage>/orga-audit-1221/review-30.md", "landed": "78184d161f58 2026-12-20", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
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

Updated: 2026-12-20 03:35 CET (agy-ea3b, clean handover)
Commit: landed on `origin/main` as `ea7261faac` (`land/fix1286-r4`, branch `fix/1286-land-package-no-silent-drop-1219` @ `c384ed3bd3`; worktree removed)
Implemented: `tools/land_package.sh` strips `origin/` and `refs/remotes/origin/` prefixes and fails fast before baking on missing refs, unexpected `untrailed` errors (exit != 0, 3), non-conflict merge failures (0 unmerged paths), and `--resume` merge conflicts; 14 integration tests in `tests/test_land_package.py`.
Validation: ADR 0371 independent review passed (`c0af8532b021`); `quick_gate.sh --landing` PASSED (62/62 Python modules, 0 failed); landed on `origin/main`.
Next action: none (landed; ready for closure on test-only proof).
Blockers / unverified: none.

## Independent review 2026-12-22 · da187905b6 · Orga reviewer subsession 2026-12-22 (Claude)

- reviewer: Orga reviewer subsession 2026-12-22 (Claude)
- model: claude-opus-5-6
- day: 2026-12-22
- sha: da187905b6
- verdict: land
- check: test_land_package.py
- source: <storage>/orga-audit-1221/review-30.md
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
