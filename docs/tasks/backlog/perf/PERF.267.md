---
id: "PERF.267"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Longest frame while story 3600 and story 420 are answered on a full record"}
worker_size: "small"
topic_plan: "self"
fast_check: "inspector_smoke"
deep_check: "Ask story 3600 of a game with half an hour of record and read the long-frame log"
implementers: ["Freezes 1227", "c74bcfb7-954e-49a8-96a9-47c1a91ce4ab"]
landed: "0cac51e66578 2026-12-27"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "751323c1e8fa", "verdict": "land", "check": ["inspector_smoke", "client_inspect_smoke"], "remaining": "longest frame on the laptop for story 3600 on half an hour of record", "source": "<storage>/reviews-1227/review-perf-freezes.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "0cac51e66578 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# PERF.267 — An attached session's story request freezes the game for 5 to 6 seconds and then answers that it is too large
## Goal and scope

Request: the user, 2026-12-27, about this play session: "Search for other bugs, problems, unnoticed things". Found by the study of the whole session; the user did not report it.
Outcome: asking a running game for its story never stops the game, and a story too long to send is answered with the part that fits or refused at once.
Constraints: What is hidden in the record (names, pass phrases) stays hidden (FIX.1494). Reading 60 seconds of story works as now.

Fact and owner: new: none; the record is `InspectorRecord`, read by `Inspector`

## Acceptance

- With half an hour of record, `story 3600` and `story 420` hold no frame over 33 ms.
- A request that is too large is refused before the work is done, or answered in parts; the answer says how many seconds fit.

## Validation

inspector_smoke, and the longest frame while both requests are answered on a full record.

## Decisions and evidence

Laptop, 2026-12-27, 12:40 to 13:36 local time, code `049c22b380`. Files in `<storage>/perf/live-1227-position/`: the client log `indemma-2026-12-27-124049-145754.log`, the all-log `all-2026-12-27-125105.log`, the frame recorder `full/frames-recorded.jsonl`. Study: `<storage>/topics/session-study-1227/FINDINGS.md`.

- 13:20:25 one frame of 5,897 ms, 5,856 of it `session.hands` (client log line 1692); 13:23:36 one of 5,314 ms, 5,254 of it `session.hands` (line 1702); 13:10:21 one of 1,007 ms, 949 of it `session.hands` (line 1639). The player was in the game each time.
- They match our own support requests: `story 3600` and `story 420` were both answered "the answer is too large to send: ask for less" (`story-full.json`, `story-late.json`), so the player paid eleven seconds of freeze for nothing.
- Read from the code: the word `story` in `src/runtime/app/inspector.gd` spells out every entry asked for in one frame, the answer is masked and serialized, and only then does `ClientPort.tell()` compare its size with the limit (`src/runtime/app/game_hands.gd`, `answer()`).

## Handoff / resume

Updated: 2026-12-27
Commit: none
Implemented: nothing
Validation: none; found by reading logs and code, no test was run
Next action: measure or replay the case, then fix
Blockers / unverified: what is marked as read from the code or as a guess above

## Fix 2026-12-27

Fixed on perf/freezes-1227 @ 751323c1e8. Story, wire and trace run on a worker; story and wire stop at 8 MB and say how many seconds fit. Rented machine, story 3600 of a 21 MB record: longest frame 1132 ms and refused before, 12.3 ms and answered after (idle 12.9 ms). inspector_smoke passes. Left: the longest frame on the laptop.

## Independent review 2026-12-27 · 751323c1e8fa · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: 751323c1e8fa
- verdict: land
- check: inspector_smoke, client_inspect_smoke
- remaining: longest frame on the laptop for story 3600 on half an hour of record
- source: <storage>/reviews-1227/review-perf-freezes.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
