---
id: "FIX.1722"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Small fixes"
verification: {"test": "tests/test_headless_gpu_run.py: unattended runs name the silent audio driver"}
topic_plan: "self"
fast_check: "tests/test_headless_gpu_run.py"
deep_check: "tests/test_play_server.py"
review: {"reviewer": "indemma-reviewer (fresh read-only agent, Opus)", "day": "2026-12-25", "sha": "173a7dba90aa", "verdict": "land", "check": ["test_headless_gpu_run.py"], "source": "storage/small-fixes-1225/review-1722.md", "topic": {}, "recorded_by": "5ecc9e93-87be-5f95-9c96-cd78e101d8e7"}
implementers: ["5ecc9e93-87be-5f95-9c96-cd78e101d8e7", "Small fixes"]
stage: "handed-over"
branch: "fix/1722-1225"
worktree: "mume3d-silent-runs"
assignment: {"session": "5ecc9e93-87be-5f95-9c96-cd78e101d8e7", "name": "Small fixes", "machine": "archalpha", "worktree": "mume3d-silent-runs", "branch": "fix/1722-1225", "started": "2026-12-25T09:44:49Z"}
---

# FIX.1722 — Unattended runs play the game's sound on the desktop
## Goal and scope

Request (session "Bug fix tickets", status board 2e0b0c4b4529, 2026-12-25): "User heard game music from arch's headphones: a play_server test run (storage/play-server/20261225-101820-t4, tools/play_driver.gd) plays sound on the desktop. Please ticket and fix: unattended runs (play server, headless_gpu_run captures) use a silent audio driver unless a test asks for sound"
Outcome: a run nobody plays (a tool or test script, the play server, an off-screen capture) starts Godot with `--audio-driver Dummy`, decided in one place that every such launcher uses. A run that names its own `--audio-driver` keeps it. The user's own game start is unchanged.
Constraints: no per-tool special cases; ADR 0019 (remove the cause).

Fact and owner: none

## Acceptance

- `run.sh` with `--script`, and `tools/headless_gpu_run.sh` in every display mode, pass `--audio-driver Dummy` to the engine.
- A caller's own `--audio-driver X` is passed once, unchanged.
- A plain `./run.sh` game start passes no audio driver.
- The play server's run is silent.

## Validation

- tests/test_headless_gpu_run.py (a stand-in engine records its arguments, one case for each acceptance line)

## Decisions and evidence

None yet.

## Handoff / resume

Next action: implement on fix/1722-1225.

## Independent review 2026-12-25 · 173a7dba90aa · indemma-reviewer (fresh read-only agent, Opus)

- reviewer: indemma-reviewer (fresh read-only agent, Opus)
- day: 2026-12-25
- sha: 173a7dba90aa
- verdict: land
- check: test_headless_gpu_run.py
- source: storage/small-fixes-1225/review-1722.md
- recorded_by: 5ecc9e93-87be-5f95-9c96-cd78e101d8e7
