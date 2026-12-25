---
id: "FEAT.732"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "Small fixes"
verification: {"test": "test_play_server.py: stand-in keeper answers list/value/sell/buy, numbered items 2.helm work, pager pauses and continues"}
topic_plan: "self"
fast_check: "tests/test_play_server.py"
deep_check: "tools/play_server.py check"
review: {"reviewer": "indemma-reviewer (fresh read-only agent)", "model": "pro", "day": "2026-12-25", "sha": "ef6b20d55d8e", "verdict": "land", "check": ["test_play_server.py"], "source": "storage/small-fixes-1225/review-732.md", "topic": {}, "recorded_by": "unregistered"}
implementers: ["Small fixes"]
stage: "handed-over"
branch: "feat/732-play-server-keeper-1225@ef6b20d55d8edfbfee9295f3910b98020f01a009"
worktree: "mume3d-play-server-732"
stage_note: "reviewed LAND, quick_gate --landing PASSED (3/3 + 22 Python modules)"
assignment: {"session": "Small fixes", "name": "Small fixes", "machine": "archalpha", "worktree": "mume3d-play-server-732", "branch": "feat/732-play-server-keeper-1225@ef6b20d55d8edfbfee9295f3910b98020f01a009", "started": "2026-12-25T23:00:26Z"}
---

# FEAT.732 — Play server: the stand-in MUME has a keeper who buys and sells, numbered things and a pager
## Goal and scope

Request: the session "UX & UI track: finish and land", 2026-12-22, for FIX.1512, after the user's "Align with C++ and testing sessions". To be filed, not built now.
Outcome: a play-server plan can replay a sale with the real client: which thing a second Sell names, and what a long list does.
Depends on: FEAT.707 on main. The first point may be built with FIX.1512; then it falls away here.
Constraints: stand-in only, nothing sent to the real MUME; the keeper's words come from recorded logs, never invented; no live recording is quoted (`docs/manual/live-play.md`).

What is missing in `tools/play_server/stand_in.py` today: carried things are a plain list, a new one is added at the end, a word matches whole words only; there is no keeper, no `sell`, `value`, `list` or `buy`, and no pager.

Fact and owner: none new.

## Acceptance

- A gained thing stands first in the list, as MUME lists it (109 of 120 cases, carried-numbers-1222.md of FIX.1512); `2.helm` names the second; a number too high gets MUME's refusal.
- A keeper answers `list`, `value`, `sell` and `buy` in MUME's recorded words, and the carried list and its numbers follow at once.
- A list longer than the page stops at MUME's pager; return goes on, `q` ends it.
- A plan under `tools/play_tests/` sells one of two helms from the inventory window and presses Sell again before the new listing: nothing is sent for the other helm.

## Validation

- `tests/test_play_server.py` for the stand-in's answers
- `tools/play_server.py check NAME` for the plan, by hand; plans are not part of the quick lists

## Decisions and evidence

- Size, by reading: numbers and the order about 20 lines, a keeper about as much again, the pager on top.

## Handoff / resume

Updated: 2026-12-22 Europe/Berlin
Commit: none
Implemented: nothing
Validation: none
Next action: after FEAT.707 and FIX.1512
Blockers / unverified: whether the logs hold the keeper's words for every case

## Independent review 2026-12-25 · ef6b20d55d8e · indemma-reviewer (fresh read-only agent)

- reviewer: indemma-reviewer (fresh read-only agent)
- model: pro
- day: 2026-12-25
- sha: ef6b20d55d8e
- verdict: land
- check: test_play_server.py
- source: storage/small-fixes-1225/review-732.md
- recorded_by: unregistered
