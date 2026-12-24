---
id: "FIX.1551"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "mume-9f"
verification: {"test": "The three walls meet their stretch without an exception"}
topic_plan: "self"
fast_check: "room_windows_smoke"
deep_check: "tools/quick_gate.sh --landing"
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-24", "sha": "cc68d1ff7a16", "verdict": "land", "check": ["test_side_miniature.py"], "source": "<storage>/topics/bugfixing-1223/review-1551.md; judged f52d685d88, the commit after it only corrects the docstring as the reviewer asked", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Sonnet worker of the Bugfixing session", "mume-9f"]
stage: "handed-over"
branch: "fix/1551-three-walls-test-1224@cc68d1ff7a167cb9e82fae66f89ae92ce535c015"
worktree: "mume3d-bf-1551"
stage_note: "Test only: room_windows_smoke green on main a52da4ac3f; review LAND; gate PASSED on the rented machine 17 s; handover_check ok; no bake"
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "mume-9f", "machine": "archalpha", "worktree": "mume3d-bf-1551", "branch": "fix/1551-three-walls-test-1224@cc68d1ff7a167cb9e82fae66f89ae92ce535c015", "started": "2026-12-24T00:01:45Z"}
---

# FIX.1551 — Three baked walls miss their stretch by 1.1 to 1.6 cm (117677, 117725, 1699 north); room_windows_smoke names them until the cure is baked
## Goal and scope

Request: the user, 2026-12-23 11:16, on whether bake2 may land with this red: 'Land now'; the cure is for the next bake.
Outcome: 117677, 117725 and 1699 north meet their stretch within the one limit of rooms.meet, and room_windows_smoke names no exception.
Depends on: none
Constraints: none beyond AGENTS.md

Fact and owner: rooms.meet (b1e7e53236)

## Acceptance

- 1699 north is measured with rooms.meet, as the two Bree pairs were.
- The three walls meet their stretch, and their entries leave room_windows_smoke.

## Validation

- `room_windows_smoke` on the baked world; a Python test on the made-up shape of 1699 north.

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

## Note 2026-12-23

2026-12-23: measured on bake2's world: 117677 and 117725 1.07 cm, 1699:north 1.60 cm. The user, 11:16, asked whether bake2 may land with this red: 'Land now'. The test names the three on fix/bake2-three-walls-named-1223. Cure in the next bake: rooms.meet, one limit (b1e7e53236); it was counted for the two Bree pairs, NOT yet for 1699:north, so measure that wall there and take the three entries out.

## Note 2026-12-23

2026-12-23 11:33: the coordinator lands bake2 with the whole room_windows_smoke PARKED (fix/bake2-park-windows-1223 @ d965ddeafb, the user: 'Land anyway'). fix/bake2-three-walls-named-1223 @ 433a537d31 is not used. The next bake group moves the smoke back to the map tier, green on its world, and measures 1699:north.

## Note 2026-12-23

Calculated 2026-12-23 with the next bake's code (fix/1551-three-walls-1223 @ 8ce73a9e63, a test only): 117677 and 117725 miss by 0.05 cm instead of 1.07, 1699 north by 0.05 cm; all within 1 cm. Not explained: bake2's world showed 1.60 cm at 1699 north, rounding of the rows gives only 0.53. Last proof: room_windows_smoke on the world of the next bake; take the three exceptions out if they are on main by then.

## Note 2026-12-24

room_windows_smoke green on main a52da4ac3f, the world of the bake of 2026-12-24 (rented run probe-bugfixing-main-1224-1224-004458-34334); no exception for the three walls is on main. Left: the Python test on the shape of 1699 north.

## Independent review 2026-12-24 · cc68d1ff7a16 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-24
- sha: cc68d1ff7a16
- verdict: land
- check: test_side_miniature.py
- source: <storage>/topics/bugfixing-1223/review-1551.md; judged f52d685d88, the commit after it only corrects the docstring as the reviewer asked
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
