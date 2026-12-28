---
id: "FEAT.864"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Disk clean-up"
verification: {"scenario": "Idle landed worktrees go with their branch after a landing; those holding work stay and are named"}
topic_plan: "self"
fast_check: "python3 -B -m unittest tests.test_worktree_sweep"
deep_check: "python3 -B -m unittest tests.test_landing"
review: {"reviewer": "independent indemma-reviewer", "day": "2026-12-28", "sha": "08903317c63d", "verdict": "land", "check": ["test_worktree_sweep.py"], "source": "reviewer's hand-back in the disk clean-up session, 2026-12-28", "topic": {}, "recorded_by": "913429f4-8c7f-5fc5-b6a2-ca3812b8bd54"}
implementers: ["913429f4-8c7f-5fc5-b6a2-ca3812b8bd54", "Disk clean-up"]
stage: "baking"
branch: "feat/worktree-cleanup-1228"
worktree: "mume3d-worktree-cleanup-1228"
stage_note: "package nb6b-1228"
assignment: {"session": "913429f4-8c7f-5fc5-b6a2-ca3812b8bd54", "name": "Disk clean-up", "machine": "archalpha", "worktree": "mume3d-worktree-cleanup-1228", "branch": "feat/worktree-cleanup-1228", "started": "2026-12-28T10:57:57Z"}
---

# FEAT.864 — Landings clear the worktrees whose work is on main
## Goal and scope

Request: the user, 2026-12-28: "Clean up finished worktrees, delete finished branches both local and remote." and, to the
proposal that sessions remove their worktree after landing and push unpushed work: "Do so, make sure thatthis is part of
the skill and scripts".
Outcome: a landing removes the worktrees whose work is on main, with their local branch, and names the ones that still
hold work; the clean-up and hand-over skills tell a session to remove its own at LANDED. Nothing is forced or pushed.
Depends on: none
Constraints: ADR 0400 (records copy in each worktree); never touch another session's unsaved work (AGENTS.md "Integrate").

Fact and owner: whether a worktree may go: `tools/worktree_sweep.py` (`verdict`); the removal: `tools/worktree_remove.py`.

## Acceptance

- After a landing, an idle, clean worktree whose branch adds nothing to origin/main is gone with its local branch, and `.git/swept-worktrees.log` holds branch and SHA.
- A worktree with uncommitted files, commits that are only on this machine, unpublished or kept records, a process in it or recent activity stays and is named; pushed, clean ones waiting to land are counted; locked, detached, `-retain-` and landing worktrees are never touched.
- A sweep that fails or hangs does not fail the landing.
- The skills indemma-cleanup and indemma-gate-and-hand-over name the command.

## Validation

- test_worktree_sweep.py
- test_landing.py

## Decisions and evidence

- Four idle hours: the limit the user accepted for the clean-up by hand on 2026-12-28.

- Exception (review, 2026-12-28): a branch whose commits cancel out (a commit and its revert) adds nothing to main and goes too; its SHA is in the log while git keeps the commit.
- Known and left (review, minor): a locked `.records` copy leaves its registration behind; the sweep holds the landing queue for up to about two minutes.

## Handoff / resume

Updated: 2026-12-28
Implemented: tool, hook in land.sh, tests, skills and docs on feat/worktree-cleanup-1228
Next action: independent review, gate, hand-over
Blockers / unverified: none

## Independent review 2026-12-28 · 08903317c63d · independent indemma-reviewer

- reviewer: independent indemma-reviewer
- day: 2026-12-28
- sha: 08903317c63d
- verdict: land
- check: test_worktree_sweep.py
- source: reviewer's hand-back in the disk clean-up session, 2026-12-28
- recorded_by: 913429f4-8c7f-5fc5-b6a2-ca3812b8bd54
