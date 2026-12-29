---
id: "PERF.308"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Online, quiet and uncapped, waiting side tiles and room props drain while the player stands still"}
topic_plan: "self"
fast_check: "frame_budget_smoke and room_ladder_smoke, red before"
deep_check: "a laptop session in Bree and the Grey Havens: side_jobs and prop_queue return to 0"
implementers: ["Performance slow build", "a97944b2-de05-5010-968c-04ccf9c2847a"]
landed: "49eeb86da941 2026-12-30"
landed_work: "49eeb86da941"
review: {"reviewer": "indemma-reviewer (fresh context)", "model": "opus", "day": "2026-12-29", "sha": "49eeb86da941", "verdict": "land", "check": ["frame_budget_smoke", "room_ladder_smoke"], "measured": "before: in online frames of 45 ms a waiting room gets no time in 30 frames; after: it is built (room_ladder_smoke). Not measured in the game", "remaining": "the laptop session in Bree and the Grey Havens, with the before/after; four drawers in PERF.309", "source": "storage/topics/laptop-1228/slow-build-1229/review-PERF.308.md", "topic": {}, "recorded_by": "a97944b2-de05-5010-968c-04ccf9c2847a", "landed": "49eeb86da941 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# PERF.308 — Online, side tiles and room props stop being drawn while frames run past their target
## Goal and scope

Request: the user, 2026-12-29, about main 146bda4fbd: "This last build was much slower then previous. Buildings and roads did not even
load up properly." The laptop session asked why The Grey Havens took 221 s and whether the same cause can leave buildings or roads
undrawn (`<storage>/topics/laptop-1228/slow-build-1229/REQUEST.md`).
Outcome: in quiet online play, waiting side tiles and room props are drawn within seconds, however slow the frame. Not here: making
the frames themselves faster (PERF.205, PERF.206).
Depends on: none; PERF.206's branch changes the same ladder.
Constraints: ADR 0463: commands and text first; fights, enemies, traffic and backlog keep their small allowances. Its rules 10, 13 and 16
(uncapped play uses the preset's target, a reservation alone adds nothing, work stops at the deadline) starved the queues; ADR 0601 revises them.

## Acceptance

- Online, quiet, no fps cap, frames of 33 ms: waiting side tiles and props still drain; with a standing player the queues reach 0.
- In a fight, with an enemy in sight, on typing and on a backlog the allowance is as today.
- "Built PLACE" is printed when the place is built, whatever is still being built ahead.
- FILL takes no turn for work only `fill.ahead` can do.

## Validation

Fast: a case in frame_budget_smoke (a late asker in an over-target frame, online and quiet) and one in room_ladder_smoke (an unfinished
room ahead does not hold "Built" back), both red on today's code.
Deep: a laptop session, online and uncapped, in Bree and the Grey Havens: side_jobs and prop_queue in the frame rows return to 0 while standing.

## Decisions and evidence

Cause, 2026-12-29 (log reading, code reading and a Python port of the two scheduler classes; no Godot run): online,
`PlayPacing.remaining()` is 0 once a frame passes its target less 2 ms (10 ms uncapped with "near" props). `side_draw.near` and
`fill.ahead` ask late and get nothing. In one session side tiles and props stood still from 16:37 until the link closed at 17:19:26;
then they drained within about 10 s. Rows, numbers and what is not shown: `<storage>/topics/laptop-1228/slow-build-1229/FINDINGS.md`.

The Bree sighting at about 15:50 is not explained by this: every queue was empty in that session's rows.

The user, 2026-12-29, on the first proposal (4 ms for waiting scenery in a slow frame): "This is actually not nice, we should lower the fps
outselfs, to 30 or so and let the whole rest budget go into filling the scene"; then "This should be automatic". Recorded as ADR 0601.
Built: it replaces the old catch-up mode, which needed a frame cap, a standing player and eight waiting rooms.

## Handoff / resume

Updated: 2026-12-29
Commit: 49eeb86da9 on perf/308-fill-at-30
Implemented: ADR 0601. Quiet online play aims at 33 ms while visible scenery is missing; the queue whose turn it is gets up to 2 ms past the
deadline; ceilings and roofs queue in a full frame too; "Built" no longer waits for rooms built ahead; FILL claims no turn for them.
Validation: landing gate PASSED on 49eeb86da9 (rented machine; tests4.log and gate4.log in `<storage>/topics/laptop-1228/slow-build-1229/`).
Independent review: LAND on 49eeb86da9 (review-PERF.308.md there). In frames of 45 ms, online: 0 of 30 frames build without a granted turn, with one the room is finished.
Next action: land; then the deep check on the laptop, which gives the before/after in the game
Blockers / unverified: no before/after measured in the game yet. The laptop's own frames.jsonl was not sent. The Bree sighting at 15:50 stays
unexplained. Four drawers that never claim a turn: PERF.309

## Independent review 2026-12-29 · 49eeb86da941 · indemma-reviewer (fresh context)

- reviewer: indemma-reviewer (fresh context)
- model: opus
- day: 2026-12-29
- sha: 49eeb86da941
- verdict: land
- check: frame_budget_smoke, room_ladder_smoke
- measured: before: in online frames of 45 ms a waiting room gets no time in 30 frames; after: it is built (room_ladder_smoke). Not measured in the game
- remaining: the laptop session in Bree and the Grey Havens, with the before/after; four drawers in PERF.309
- source: storage/topics/laptop-1228/slow-build-1229/review-PERF.308.md
- recorded_by: a97944b2-de05-5010-968c-04ccf9c2847a

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
