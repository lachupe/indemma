---
id: "FIX.1329"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "mume-c6"
verification: {"scenario": "A line with an impossible date, hour or minute reaches the core: the clock keeps its time, the link stays open and the core's timers keep running"}
topic_plan: "self"
fast_check: "indemma-libs ctest -R 'TestClock|TestProxy'"
deep_check: "indemma-libs ctest, 32 suites"
implementers: ["650beea8-1922-568e-b4e9-39c31cd8a06e", "mume-c6"]
stage: "handed-over"
branch: "feat/upstream-26.12@309c8a90"
worktree: "mume3d"
stage_note: "indemma-libs branch; ctest 32/32; a fresh reviewer read it: land. Goes in after the client's FIX.1337."
assignment: {"session": "650beea8-1922-568e-b4e9-39c31cd8a06e", "name": "mume-c6", "machine": "archalpha", "worktree": "mume3d", "branch": "feat/upstream-26.12@309c8a90", "started": "2026-12-21T21:39:20Z"}
---

# FIX.1329 — A date line that any player can write closes the link and stops the core's timers until the game restarts
## Goal and scope

The user, 2026-12-21: "Review the C++ libs we use. [...] The review the WHOLE code we use in indemma. For the pieces that we use shared with mmapper - try to avoid changes whatsoever. However warn for real critical things."

Outcome: a line ending in "of the Third Age." with impossible values no longer reaches the clock, and an exception in one
timer handler no longer disables every core timer.

Before the fix, `3 pm on Highday, the 18th of Halimath, year 2800 of the Third Age.` in any text (a description, a letter, a
board note, another player's words) put the clock's epoch in the future. The next tick threw `array::at`, the guard closed the
link, and `CoreTimerSchedule`'s running flag stayed set, so no ping and no Time.State came again until the game restarted.

Constraints: indemma-libs code is also built into the MMapper fork, so its own suites and the fork's ctest both hold.

Fact and owner: MUME's time, owner mumeproto/src/mumeproto/mumeclock.cpp.

## Acceptance

- A date or clock line with an impossible year, month, day, hour or minute changes nothing in the clock.
- After an exception in a timer handler the other core timers still fire.
- Real `time` replies set the clock as before.

## Validation

mumeproto TestClock (impossible dates) and mumecore TestProxy `coreTimerFaultTest`, both run by ctest in indemma-libs.

## Decisions and evidence

Found by the C++ review of 2026-12-21 on indemma-libs 841c82a: `<storage>/readings/cpp-review-1221/mumeproto-mumesync.md`. Findings 1 and 2. A plausible but false date line still moves the clock; that is the ticket on communication read as game facts.

## Handoff / resume

Updated: 2026-12-21 Europe/Berlin
Commit: none
Implemented: on a branch, being gated
Validation: none
Next action: gate and hand over.
Blockers / unverified: none

## Checked against the old code and upstream 2026-12-21

Both new tests fail on the code before the fix (df7222c) and pass after it. Unmodified upstream MMapper 4e53da7b has the same fault: the year-2800 line gives month -3 and toTimeOfDay throws array::at. Not tried on live MUME.
