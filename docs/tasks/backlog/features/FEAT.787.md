---
id: "FEAT.787"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Testing track"
verification: {"test": "stand_in answers list/buy/sell/value, guild prac, inn offer, trophy, and news in MUME format verified against MMapper's parser, and replay.py skips NUL-padded .mov lines."}
worker_size: "small"
topic_plan: "docs/plan/testing-track.md"
fast_check: "python3 -m unittest tests.test_play_server"
deep_check: "Headless stand-in play session opening Shop, Guild, Inn, Trophies, and News with real content"
track: "Testing track"
review: {"reviewer": "indemma-reviewer subagent 802406e0", "day": "2026-12-25", "sha": "4de30e75d9ee", "verdict": "land", "check": ["test_play_server.py"], "source": "subagent 802406e0-22ae-4c8f-bb42-39c1eb39204f", "topic": {}, "recorded_by": "unregistered"}
implementers: ["Testing track", "indemma-fixer subagent e0aae5ed"]
stage: "handed-over"
branch: "feat/787-standin-trade-news@4de30e75d9ee66ddcf891637b700f5df771d5441"
worktree: "mume3d-feat-787"
stage_note: "ready for coordinator; review LAND (test_play_server.py) recorded"
assignment: {"session": "Testing track", "name": "Testing track", "machine": "archalpha", "worktree": "mume3d-feat-787", "branch": "feat/787-standin-trade-news@4de30e75d9ee66ddcf891637b700f5df771d5441", "started": "2026-12-25T16:53:36Z"}
---

# FEAT.787 — Teach stand-in play server MUME-formatted shop, guild, inn, trophy, and news replies, and skip NUL padding in .mov replay
## Goal and scope

Request: Testing track roadmap step 2 ("Left: Trading and News with real content (the stand-in gives none)") + NUL-byte padding line found in real `.mov` replay (`ennor_stonedoor.mov`). User, 2026-12-25: "Go on, make sure to test your fixes".
Outcome:
1. Teach `tools/play_server/stand_in.py` real MUME-formatted replies (matching MMapper's C++ trade/news parsers in `MMapper/tests/`) for:
   - Shop (`list`, `buy`, `sell`, `value`, `show`) when in a shop room (e.g. room with `SHOP` mobflag/flag or after `world shop ...`),
   - Guild (`prac` / `prac <skill>`) when in a guild room (room with `GUILD` / `TEACHER` flag or after `world guild ...`), returning a teacher table + practising a skill,
   - Inn (`offer`) when in a `RENT` room (like `START_ROOM` 3926, The Crown of Arnor Inn),
   - Trophies (`trop` / `trophy`),
   - News (`news`, `news tail 20`, `news whole`, `news <N>`, `news search <word>`).
2. In `tools/play_server/replay.py`, strip leading NUL bytes and skip NUL-only padding lines in `.mov` files (as found in real powwow recordings).
Depends on: none
Constraints: Copy exact MUME line formats from MMapper's trade tests / `tests/wave4_dialogs_smoke.gd` (never invent formats); keep all existing `stand_in` commands and `tests/test_play_server.py` passing; no comments in code.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- `stand_in` answers `offer` (in a RENT room), `list`/`buy`/`sell`/`value` (in a shop room), `prac`/`prac <skill>` (in a guild room), `trop`/`trophy`, and `news`/`news tail 20`/`news <N>` with MUME-formatted text that MMapper's embedded core parses into `MMapper.Inn.Offer`, `MMapper.Shop.List`, `MMapper.Shop.Deal`, `MMapper.Guild.Teacher`, `MMapper.Guild.Practised`, `MMapper.Char.Trophies`, and `News` posts.
- `replay.py` skips NUL-only lines and strips leading NUL bytes in `.mov` files without raising `ValueError`.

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

## Independent review 2026-12-25 · 4de30e75d9ee · indemma-reviewer subagent 802406e0

- reviewer: indemma-reviewer subagent 802406e0
- day: 2026-12-25
- sha: 4de30e75d9ee
- verdict: land
- check: test_play_server.py
- source: subagent 802406e0-22ae-4c8f-bb42-39c1eb39204f
- recorded_by: unregistered
