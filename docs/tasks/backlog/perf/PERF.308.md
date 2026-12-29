---
id: "PERF.308"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Performance slow build"
verification: {"scenario": "Online, quiet and uncapped, waiting side tiles and room props drain while the player stands still"}
topic_plan: "self"
fast_check: "frame_budget_smoke and room_ladder_smoke, red before"
deep_check: "a laptop session in Bree and the Grey Havens: side_jobs and prop_queue return to 0"
implementers: ["Performance slow build", "a97944b2-de05-5010-968c-04ccf9c2847a"]
stage: "in-progress"
branch: "perf/308-fill-at-30"
worktree: "mume3d-perf-308"
assignment: {"session": "a97944b2-de05-5010-968c-04ccf9c2847a", "name": "Performance slow build", "machine": "archalpha", "worktree": "mume3d-perf-308", "branch": "perf/308-fill-at-30", "started": "2026-12-29T19:40:01Z"}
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
Implemented: nothing yet
Validation: none; Godot was held for package wide1229b
Next action: the user's answer on the proposal, then the two red smokes
Blockers / unverified: the laptop's own frames.jsonl (it holds `pacing`, `allowance_us`, `wait_queue`) was not sent; it would confirm the state "clear"
