---
id: "FEAT.795"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Testing track"
verification: {"scenario": "Both tools/play_server.py check trading and tools/play_server.py check news pass end-to-end on the stand-in with 0 errors."}
worker_size: "small"
topic_plan: "docs/plan/testing-track.md"
fast_check: "python3 -m unittest tests.test_play_server"
deep_check: "tools/play_server.py check trading and tools/play_server.py check news on the stand-in"
track: "Testing track"
review: {"reviewer": "indemma-reviewer subagent 453e6518", "day": "2026-12-26", "sha": "8f74191672c0", "verdict": "land", "check": ["test_play_server.py", "inspector_smoke"], "source": "subagent 453e6518-7895-4ce9-a71b-5bafe4aee085", "topic": {}, "recorded_by": "unregistered"}
implementers: ["Testing track", "indemma-fixer subagent aa03aa67"]
stage: "handed-over"
branch: "feat/795-play-test-plans@8f74191672c06425ab75f40bd5a14cdfaf4ad451"
worktree: "mume3d-feat-795"
stage_note: "ready for coordinator; review LAND (test_play_server.py, inspector_smoke) + live check trading/news passed"
assignment: {"session": "Testing track", "name": "Testing track", "machine": "archalpha", "worktree": "mume3d-feat-795", "branch": "feat/795-play-test-plans@8f74191672c06425ab75f40bd5a14cdfaf4ad451", "started": "2026-12-26T08:55:28Z"}
---

# FEAT.795 — Add repeatable stand-in play test plans for Trading (Inn, Trophies, Shop, Guild) and News
## Goal and scope

Request: Testing track roadmap step 5 ("Saved plans. Turn the sessions of steps 1 and 2 worth repeating into `tools/play_tests/` files.").
Outcome: Add two repeatable stand-in play test plans under `tools/play_tests/`:
1. `tools/play_tests/trading.txt`: logs into stand-in, verifies Inn (`offer`), Trophies (`trop`), Shop (`list` with `world person a shopkeeper`), Guild (`world room 71` + mismatched keeper description -> `"Glorfindel teaches skills"` with `Bash`, guarding FIX.1744), and leaving the guild room (`world room 3926` -> `"No teacher answered here"`, guarding FIX.1731).
2. `tools/play_tests/news.txt`: logs into stand-in, opens News (`#window news`), fetches unread/all posts (`send news`), verifies `GlobalReaderWindow` lists `#21002` / `#21003`, and opens/reads a post (`send news 21002`).
Depends on: FEAT.787, FIX.1731, FIX.1744
Constraints: Plans must follow `tools/play_server/plans.py` syntax (validated by `tests/test_play_server.py`) and pass live via `tools/play_server.py check trading` and `tools/play_server.py check news`.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- `tools/play_server.py plans` lists `trading` and `news` cleanly with valid headers.
- `tools/play_server.py check trading` and `tools/play_server.py check news` both pass end-to-end on the stand-in with 0 Godot errors.

## Validation

- `tests/test_play_server.py`
- `tools/play_server.py check trading`
- `tools/play_server.py check news`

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

## Independent review 2026-12-26 · 8f74191672c0 · indemma-reviewer subagent 453e6518

- reviewer: indemma-reviewer subagent 453e6518
- day: 2026-12-26
- sha: 8f74191672c0
- verdict: land
- check: test_play_server.py, inspector_smoke
- source: subagent 453e6518-7895-4ce9-a71b-5bafe4aee085
- recorded_by: unregistered
