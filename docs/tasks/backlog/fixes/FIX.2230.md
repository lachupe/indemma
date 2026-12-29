---
id: "FIX.2230"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Hardening"
track: "Hardening"
verification: {"scenario": "A test helper run with GIT_DIR and GIT_WORK_TREE set leaves that repository's config unchanged"}
topic_plan: "self"
fast_check: "test_git_env"
deep_check: "landing gate"
stage: "baking"
branch: "fix/2230-test-git-env-1229@c633a4114d92155707552b2fdec705ee763f0361"
worktree: "mume3d-h2230"
stage_note: "package nb15"
assignment: {"session": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "name": "Hardening", "machine": "archalpha", "worktree": "mume3d-h2230", "branch": "fix/2230-test-git-env-1229@c633a4114d92155707552b2fdec705ee763f0361", "started": "2026-12-29T02:29:50Z"}
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening"]
review: {"reviewer": "indemma-reviewer (fresh agent), landing repair", "day": "2026-12-29", "sha": "7a9d403399ce", "verdict": "land", "check": ["test_git_env.py"], "source": "<storage>/tmp/hardening/review-2214b.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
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

## Note 2026-12-29

29 Dec: reproduced against a throwaway repository: test_publish_pending writes user.name and commit.gpgsign into the repository GIT_DIR names, and git init with GIT_WORK_TREE set writes core.worktree. 91 Python test files name git, 72 of them init, clone or worktree. Cure in one place: tests/__init__.py drops git's location variables before any test module loads. Red before, green after: test_git_env.

## Note 2026-12-29

Scope of acceptance 1, set by the session Hardening after the review of 29 Dec: covered is every start the repository's own runners and the manual use (python3 -m unittest tests.X, tests/py_tests.sh, the quick gate), the reported case among them. NOT covered: python3 tests/test_x.py and unittest discover -s tests, which never import the tests package; no runner uses them, and covering them would need a line in about 900 test files. Counted: 91 test files call git, 72 make a repository.

## Independent review 2026-12-29 · 7c63b91bb997 · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- day: 2026-12-29
- sha: 7c63b91bb997
- verdict: land
- check: test_git_env.py
- source: storage/tmp/hardening/review-2230-2214.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 892d3373f213 · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- day: 2026-12-29
- sha: 892d3373f213
- verdict: land
- check: test_git_env.py
- source: storage/tmp/hardening/review-2230-2214.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 7a9d403399ce · indemma-reviewer (fresh agent), landing repair

- reviewer: indemma-reviewer (fresh agent), landing repair
- day: 2026-12-29
- sha: 7a9d403399ce
- verdict: land
- check: test_git_env.py
- source: <storage>/tmp/hardening/review-2214b.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40
