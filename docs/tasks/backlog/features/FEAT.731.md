---
id: "FEAT.731"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Small fixes"
verification: {"scenario": "tools/play_server.py check with the play-through plan passes with nobody present, and names the step when a window keeps the state of the session before"}
topic_plan: "self"
fast_check: "the play-through plan against the stand-in"
deep_check: "the same plan with a planted window that keeps its old list"
implementers: ["Small fixes", "e45d09ce-b2cf-48a5-8495-f0e16683fa79"]
stage: "in-progress"
branch: "feat/731-play-through-1226"
worktree: "mume3d-play-731"
stage_note: "Implementing play-through test ahead of FEAT.711 per user 2026-12-26 '2 go'"
assignment: {"session": "e45d09ce-b2cf-48a5-8495-f0e16683fa79", "name": "Small fixes", "machine": "archalpha", "worktree": "mume3d-play-731", "branch": "feat/731-play-through-1226", "started": "2026-12-26T16:54:49Z"}
---

# FEAT.731 — Play-through test: log in, trade, rent and log in again, with every window in the right state
## Goal and scope

Request: the user, 2026-12-21: "Review all tests in the project ... Optimize, retire, find uncovered places (check bugreports from before)". Proposed by the Tests session from that review.
Order, the user, 2026-12-22: "Window test first", to the question "Build the play-through test before the window test (FEAT.711)?" (recommended was the play-through; answered in the session "Wrapping up"). Superseded 2026-12-26: the user replied `"2 go"` to proceeding with FEAT.731 ahead of FEAT.711.
Outcome: one test plays a short session from end to end, without the real MUME: log in, look at what is carried and worn, sell and buy one thing, rent, log in again. After each step every open window shows the state of now, nothing of the session before.
Out of scope: windows that do not fit the screen (FEAT.711); an unattended login to the real MUME (its rules forbid it, FEAT.707).
Depends on: FEAT.707 on main (the play server and its stand-in of MUME). (Order hold on FEAT.711 superseded 2026-12-26 by user `"2 go"`.)
Constraints: ADR 0021 (a rule, no recorded pictures).

Fact and owner: none

## Acceptance

- The session runs with nobody present against the stand-in and ends with a pass or the name of the step that failed.
- After a sale the carried list, its item words and the purse are right before the next command goes out.
- After rent no window holds a thing, a person or a price of the session that ended; after the second login each shows what the new session says.
- A planted fault, a window that keeps its old list over the second login, fails it.
- It stands outside the worker gate if it needs more than a few seconds; its time is written here.

## Validation

A plan of the play server (`tools/play_tests/`), run by `tools/play_server.py check`. Single rules it finds go into the fast smokes of their window.

## Decisions and evidence

- Why it is wanted: of the 111 reports of the class "interface" only about 15 are about fit or cut text (FEAT.711 names them). The larger share is a window or button with an old or wrong state, which the window test does not find.
- What is there (read 2026-12-22, `feat/707-play-server` @ 5f11c2deca): the plan `whole-session` logs in, walks, survives a broken package, rents and notices a lost link. The stand-in answers `inventory` and `drop`; it has no shop, no `sell` or `buy`, and no plan logs in a second time. Those are the parts to add.
- Related: FIX.1512 (after a sale the inventory keeps the old item words).

## Handoff / resume

Updated: 2026-12-26
Commit: none
Implemented: starting on branch `feat/731-play-through-1226` (worktree `mume3d-play-731`)
Validation: none yet
Next action: implement `lacks` assertion, stand-in worn/Rover/bare-`info`, `tools/play_tests/play-through.txt`, and `tests/test_play_server.py`, then run against `vast-9950x` with planted-fault proof
Blockers / unverified: none (FEAT.707 is on main; FEAT.711 order hold superseded 2026-12-26 by user `"2 go"`)
