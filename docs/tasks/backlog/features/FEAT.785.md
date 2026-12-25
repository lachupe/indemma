---
id: "FEAT.785"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "feat-785"
verification: {"test": "world replay supports powwow .mov files (sleep/line/prompt) with speed and cap parameters asynchronously, plus world replay-stop, while keeping wire.jsonl replay working."}
worker_size: "small"
topic_plan: "docs/plan/testing-track.md"
fast_check: "python3 -m unittest tests.test_play_server"
deep_check: "Replay a real .mov log snippet from the archive through the stand-in play server into the headless client"
track: "Testing track"
implementers: ["Testing track", "feat-785", "indemma-fixer subagent 68b96ffc"]
review: {"reviewer": "indemma-reviewer subagent 413e2d91", "day": "2026-12-25", "sha": "15291cfcafbe", "verdict": "land", "check": ["test_play_server.py"], "source": "subagent 413e2d91-0c56-412b-8cf3-d78ea516e3d2", "topic": {}, "recorded_by": "unregistered"}
stage: "baking"
branch: "feat/785-timed-mov-replay"
worktree: "mume3d-feat-785"
stage_note: "package nl1640"
assignment: {"session": "feat-785", "name": "feat-785", "machine": "archalpha", "worktree": "mume3d-feat-785", "branch": "feat/785-timed-mov-replay", "started": "2026-12-25T15:19:39Z"}
---

# FEAT.785 — Timed powwow .mov log replay in the stand-in play server
## Goal and scope

Request: The user, 2026-12-25: "we can try to replay mume input of my old logs, with timings. Without my keys, but we can see what happens, what ends up in which state etc. I have a collection of a year worth of logs ... .mov fils contain sleep commands or so ... So you can take snipplets for testing, or develop a testing fake mume server for testing, which produces output using logs".
Outcome: Extend `tools/play_server/stand_in.py` (`world replay`) to replay powwow `.mov` recordings (`sleep <ms>`, `line <text>`, `prompt <text>` + telnet `IAC GA`) asynchronously with optional `speed=<float>` and `cap=<seconds>` parameters (and `world replay-stop` to cancel an active replay), while keeping existing `wire.jsonl` replay working. Document in `tools/play_server/front.py` and `docs/manual/live-play.md`.
Depends on: none
Constraints: No personal log data committed; existing `wire.jsonl` replay and all `tests/test_play_server.py` tests keep passing; no comments in code.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- `world replay FILE [speed=N] [cap=S]` replays powwow `.mov` files (`sleep <ms>`, `line ...`, `prompt ...`) asynchronously with `line` as CRLF text, `prompt` as text + `IAC GA`, and `sleep` scaled by `speed` and capped at `cap` seconds without blocking control commands.
- `world replay-stop` cancels any active replay task cleanly (and `close()` / disconnect also cancels it).
- `world replay FILE` on an existing `wire.jsonl` recording continues to work unchanged.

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

## Independent review 2026-12-25 · 15291cfcafbe · indemma-reviewer subagent 413e2d91

- reviewer: indemma-reviewer subagent 413e2d91
- day: 2026-12-25
- sha: 15291cfcafbe
- verdict: land
- check: test_play_server.py
- source: subagent 413e2d91-0c56-412b-8cf3-d78ea516e3d2
- recorded_by: unregistered
