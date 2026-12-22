---
id: "FIX.1332"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "TestMumeCore: a drop at the password prompt and a reconnect, a rent and another character, and the Log's rules after a change of character, as the acceptance says"}
worker_size: "medium"
topic_plan: "self"
fast_check: "indemma-libs TestMumeCore"
deep_check: "indemma-libs ctest, all suites"
landed: "indemma-libs:8616a94ea431 2026-12-22"
implementers: ["650beea8-1922-568e-b4e9-39c31cd8a06e", "C++ libraries review and sync"]
review: {"reviewer": "indemma-reviewer, fresh subagent of 2026-12-22", "day": "2026-12-22", "sha": "indemma-libs:8616a94ea431", "verdict": "land", "check": ["indemma-libs:TestMumeCore"], "source": "<storage>/topics/feat-715/review-join.md", "landed": "indemma-libs:8616a94ea431 2026-12-22", "topic": {}, "recorded_by": "930ca363-2328-486c-9f19-35345df82498"}
closed: "2026-12-22"
---

# FIX.1332 — State of the last connection or character carries over: echo stays off, the position sync and the Log keep the old one's room and hit points
## Goal and scope

The user, 2026-12-21: "Review the C++ libs we use. [...] The review the WHOLE code we use in indemma. For the pieces that we use shared with mmapper - try to avoid changes whatsoever. However warn for real critical things."

Outcome: a new connection starts with echo on, and a new character starts with no room, hit points, race or group of the last.

- A link lost at the password prompt leaves echo off in CommandRunner, FrontendPublishers and AbstractTelnet; trade is refused `echo off`
  until MUME sends WONT ECHO.
- FrontendServer resets the sync on disconnect only: rent, enter with another character in the dark, and Map.Position says `tracked` in the
  first character's room.
- ImportantLog::reset runs on connect only and never clears the race: the first prompt of a 40 hp character after a 400 hp one can count as a loss.

Constraints: indemma-libs code is also built into the MMapper fork, so its own suites and the fork's ctest both hold.

Fact and owner: the session's start, owner mumecore/src/frontend/FrontendServer.cpp (registerOwnHandlers).

## Acceptance

- After a drop at the password prompt and a reconnect, Session.State says echo true.
- After a rent or quit, Map.Position names no room until MUME shows the new character one.
- The Log's rules see none of the last character's figures.

## Validation

TestMumeCore cases in indemma-libs for the three sequences.

## Decisions and evidence

Found by the C++ review of 2026-12-21 on indemma-libs 841c82a: `<storage>/readings/cpp-review-1221/mumeproto-mumesync.md`. Findings 4, 6 and 14.

## Handoff / resume

Updated: 2026-12-21 Europe/Berlin
Commit: none
Implemented: nothing yet
Validation: none
Next action: refine, then fix on an indemma-libs branch.
Blockers / unverified: none

## Fixed and read in full 2026-12-22

indemma-libs fix/1332-new-session-1222 @ 8616a94ea431fc6ea462a616a0384b0c87b37935: one place forgets a session's end, a new connection gets a fresh line filter, and leaving the game resets the readers. 37 of 37 suites; Address, leak and undefined-behaviour sanitizers report nothing in our code. The topic session read the whole change and found no fault; the independent review (ADR 0521) is still to come.

## Independent review 2026-12-22 · indemma-libs:8616a94ea431 · indemma-reviewer, fresh subagent of 2026-12-22

- reviewer: indemma-reviewer, fresh subagent of 2026-12-22
- day: 2026-12-22
- sha: indemma-libs:8616a94ea431
- verdict: land
- check: indemma-libs:TestMumeCore
- source: <storage>/topics/feat-715/review-join.md
- recorded_by: 930ca363-2328-486c-9f19-35345df82498
