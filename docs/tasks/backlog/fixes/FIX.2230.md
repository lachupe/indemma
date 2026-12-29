---
id: "FIX.2230"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Hardening"
verification: {"scenario": "A test helper run with GIT_DIR and GIT_WORK_TREE set leaves that repository's config unchanged"}
topic_plan: "self"
fast_check: "test_git_env"
deep_check: "landing gate"
---

# FIX.2230 — Python tests run with GIT_DIR set write core.worktree into the shared git config and break every worktree
## Goal and scope

Request: seen by Bugfixing on arch, 28 Dec, about 22:18 to 22:23.
Outcome: no test can write into the repository it is started from.
Measured: a review ran `python3 -m unittest tests.X` (test_overlay_check, test_battlements, test_tharbad_street_edges, test_side_small and others) with GIT_DIR=mume3d/.git and GIT_WORK_TREE exported. Afterwards mume3d/.git/config held core.worktree of the review's folder and git in all worktrees read the wrong files. The line was removed by hand at 22:22:35.
Not proven: which test calls git (likely one that makes a throwaway repository with `git init`, which obeys the inherited variables).

## Acceptance

- Every test and test helper that calls git for a throwaway repository drops the inherited GIT_* variables; one helper owns that.
- A test sets GIT_DIR and GIT_WORK_TREE to a throwaway repository, runs the helper, and finds that repository's config unchanged.
- The count of tests that call git is written down.

## Validation

The new test, red before the cure; the Python tests of the quick gate.

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
