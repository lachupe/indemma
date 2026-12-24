---
id: "FIX.1618"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Disk space usage across two machines"
verification: {"test": "A landing removes the landed branches from origin and keeps the others; a package skips a removed one"}
topic_plan: "self"
fast_check: "test_landing.py, test_land_package.py"
deep_check: "the first real landing lists the branches it removed"
review: {"reviewer": "Claude-reviewer-FIX.1618", "model": "claude-opus-5-6", "day": "2026-12-24", "sha": "269142a535db", "verdict": "land", "check": ["test_landing.py", "test_land_package.py"], "source": "docs/tasks/backlog/fixes/FIX.1618.md", "topic": {}, "recorded_by": "0cab8a80-39b1-46a4-b475-99c8d1f648cd"}
implementers: ["0cab8a80-39b1-46a4-b475-99c8d1f648cd", "Disk space usage across two machines", "claude-sonnet-5-6"]
stage: "handed-over"
branch: "fix/delete-landed-branches@269142a535"
worktree: "mume3d"
stage_note: "gate and handover_check passed on the test machine; review land"
assignment: {"session": "0cab8a80-39b1-46a4-b475-99c8d1f648cd", "name": "Disk space usage across two machines", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d", "branch": "fix/delete-landed-branches@269142a535", "started": "2026-12-24T01:34:33Z"}
---

# FIX.1618 — Landing deletes the landed branches on GitHub
## Goal and scope

Request: the user, 2026-12-23, in a disk cleanup session: "Why don't we delete branches right after landing?" and then "Yes, add it".
Outcome: after its push, tools/land.sh deletes on GitHub each branch whose tip the landing brought to main. A branch with newer
commits, a branch already at main before the landing, and throwaway branches that never land are left alone.
Constraints: a failed deletion never fails a landing; ADR 0513 and 0515 landing flow unchanged.

## Acceptance

- The landed branch and a branch merged into it are gone from origin after the landing, named with their commit in the output.
- A branch with a commit that did not land, and a branch at the old main, stay.

## Validation

tests/test_landing.py

## Handoff / resume

Updated: 2026-12-23
Commit: 269142a535 (fix/delete-landed-branches)
Implemented: drop_landed_branches in tools/land.sh, one test, one line in docs/manual/landing.md.
Validation: tests/test_landing.py 82 passed on the test machine; the new test fails without the change.
Next action: land alone between packages.
Blockers / unverified: no real landing has run it yet.

## Independent review

2026-12-24, a fresh Claude Opus 5.6 subagent. Judged e0924674c7 (hold: a later package naming a deleted branch failed whole;
`release` could be deleted), 6eb9b6178d (hold: the skip ran after the room checks) and 269142a535, the merge with origin/main:
land. Checks: test_landing.py, test_land_package.py; both passed in the landing gate (82 and 59 tests). Not covered by a test:
`--resume --drop` with a listed branch that has landed, checked by reading only.

## Independent review 2026-12-24 · 269142a535db · Claude-reviewer-FIX.1618

- reviewer: Claude-reviewer-FIX.1618
- model: claude-opus-5-6
- day: 2026-12-24
- sha: 269142a535db
- verdict: land
- check: test_landing.py, test_land_package.py
- source: docs/tasks/backlog/fixes/FIX.1618.md
- recorded_by: 0cab8a80-39b1-46a4-b475-99c8d1f648cd
