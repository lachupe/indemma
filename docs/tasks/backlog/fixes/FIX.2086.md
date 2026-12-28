---
id: "FIX.2086"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A tick with its own prompt between a look and its answer files nothing false, and the look's own answer is kept"}
worker_size: "small"
topic_plan: "self"
fast_check: "collector_smoke"
deep_check: "Replay the look south of 13:10:09 with the tick between the command and its answer"
implementers: ["56caf2f3-55e4-4406-8164-a6a6b5dc681f", "Window and exit look"]
landed: "d9d9e6af9d13 2026-12-27"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "indemma-libs:92884297e138", "verdict": "land", "check": ["indemma-libs:TestItemLines"], "remaining": "core/MMapper rebuild and pin bump", "source": "<storage>/reviews-1227/review-window-and-exit.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "d9d9e6af9d13 2026-12-27"}
stage: "live"
stage_note: "Missing to close: the rest of the work: core/MMapper rebuild and pin bump; a review of what landed (it judged indemma-libs:92884297e138, the work is d9d9e6af9d13); a named check of this repository beside indemma-libs:TestItemLines \u00b7 planned: scenario \u00b7 A tick with its own prompt between a look and its answer files nothing false, and the look's own answer is kept"
track: "Bugfixing"
---

# FIX.2086 — The collector files MUME's minute lines as what an exit looks like: You are hungry. You are thirsty.
## Goal and scope

Request: the user, 2026-12-27, about this play session: "Search for other bugs, problems, unnoticed things". Found by the study of the whole session; the user did not report it.
Outcome: what the client keeps as the look of an exit, a creature or a thing is only what MUME said about it. The false entry already kept for the exit is removed.
Constraints: Answers stay out of the Log as now. A look MUME answers with nothing is still filed as "nothing to see", so it is not asked again (FIX.27).

Fact and owner: new: none; the answer is taken by `ExamineCapture` (`src/runtime/session/examine_capture.gd`) and kept by `ExitDatabase`

## Acceptance

- A minute tick ("You are hungry.", "You are thirsty.") with its own prompt between a look and its answer files nothing, and the look's own answer is filed.
- The same holds for any line the shared library already knows is not an answer, not for these two sentences alone.
- exits.json no longer describes the way south of room mume:4242926 with these words, on any player's copy that has it.

## Validation

collector_smoke with the all-log lines 3697 to 3720 replayed.

## Decisions and evidence

Laptop, 2026-12-27, 12:40 to 13:36 local time, code `049c22b380`. Files in `<storage>/perf/live-1227-position/`: the client log `indemma-2026-12-27-124049-145754.log`, the all-log `all-2026-12-27-125105.log`, the frame recorder `full/frames-recorded.jsonl`. Study: `<storage>/topics/session-study-1227/FINDINGS.md`.

- 13:10:09 the client asked `look south` by itself; the minute tick arrived with its own prompt first (all-log lines 3697 to 3708). play.log line 513: "reply to look south: exit, 32 characters".
- `full/exits.json` now holds for mume:4242926 south the description "You are hungry. You are thirsty.". It is the only such entry among the 18 exits, and mobs.json and items.json have none.
- The shared library took the same two lines for the answer too: `MMapper.Char.Command` for this look closed as `unknown` 5.6 s later with both as its text (line 3720).
- Read from the code: `ExamineCapture.output_received()` (`src/runtime/session/examine_capture.gd`) takes everything up to the next prompt as the answer, and `broke_in()` leaves out only arrivals and departures. MUME sends the tick every minute with a prompt of its own, so any look sent in that moment is open to it.

## Handoff / resume

Updated: 2026-12-27
Commit: none
Implemented: nothing
Validation: none; found by reading logs and code, no test was run
Next action: measure or replay the case, then fix
Blockers / unverified: what is marked as read from the code or as a guess above

## Fix 2026-12-27

Fixed on fix/window-and-exit-1227 (89a8ca1a24), for the joint branch integration/client-fixes-1227; library part indemma-libs fix/look-own-state-1227 (92884297e1). Correction to the evidence above: the tick at 13:10:09 had no prompt of its own; it stood inside the look's own block, whose answer was the bare prompt. Text nobody asked for starts with an empty line. Both cases are covered: an unasked block closes no look, and lines the library names as events are left out of an answer. The false entry is dropped whenever an exits file is read. collector_smoke fails on the old code and passes now (rented machine).

## Independent review 2026-12-27 · 89a8ca1a2446 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: 89a8ca1a2446
- verdict: land
- check: collector_smoke
- remaining: core/MMapper rebuild and pin bump with indemma-libs:92884297e1
- source: <storage>/reviews-1227/review-window-and-exit.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-27 · indemma-libs:92884297e138 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: indemma-libs:92884297e138
- verdict: land
- check: indemma-libs:TestItemLines
- remaining: core/MMapper rebuild and pin bump
- source: <storage>/reviews-1227/review-window-and-exit.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
