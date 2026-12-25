---
id: "FIX.1746"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Testing track"
verification: {"test": "PlayServer enforces CLIENT_LIMIT_S after client_ready (not counting slot wait or world load) and check --pictures saves step pictures when running plans like windows."}
worker_size: "small"
topic_plan: "docs/plan/testing-track.md"
fast_check: "python3 -m unittest tests.test_play_server"
deep_check: "No extra deep check beyond test_play_server and plan execution"
track: "Testing track"
implementers: ["Testing track"]
stage: "in-progress"
branch: "fix/1746-play-server-life-pictures"
worktree: "mume3d-fix-1746"
assignment: {"session": "Testing track", "name": "Testing track", "machine": "archalpha", "worktree": "mume3d-fix-1746", "branch": "fix/1746-play-server-life-pictures", "started": "2026-12-25T18:01:00Z"}
---

# FIX.1746 — Play server: client life timer starts after ready and check windows --pictures saves screenshots
## Goal and scope

Request: Testing track roadmap step 3 (2026-12-25): "`check windows --pictures` saves none; a client lives 15 minutes including the world load."
Outcome:
1. In `tools/play_server/server.py`: do not count slot wait and world load against `CLIENT_LIMIT_S` (900 s). Give `godot_slot.sh` / `headless_gpu_run.sh` headroom for slot wait + world load, and start the `CLIENT_LIMIT_S` countdown in `PlayServer` once `self.ready` is set (`let_in`), stopping the client cleanly if it runs past `CLIENT_LIMIT_S` after ready.
2. In `tools/play_server/plans.py` / `front.py` (and/or `tools/play_tests/windows.txt`): when `check ... --pictures` runs a plan, save a picture (`shot <step-slug>.png` in the session's `shots/` folder) at the end of each passing step (or when the plan has no explicit `shot` commands), so `check windows --pictures` produces screenshots of each step without requiring every plan to hardcode `shot` lines (which would fail without `--pictures`).
Depends on: none
Constraints: Running `check windows` WITHOUT `--pictures` must still pass (never call `shot` unless `--pictures` is enabled); keep all existing `tests/test_play_server.py` tests passing; no comments in changed code.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- `PlayServer` tracks client lifetime from `ready` (`let_in`), not from process spawn/slot wait, and stops the client once `CLIENT_LIMIT_S` elapses after ready.
- `check PLAN --pictures` takes a screenshot per step (into `shots/`) and `check PLAN` without `--pictures` takes none and keeps passing.

## Validation

- `tests/test_play_server.py`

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
