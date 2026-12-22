---
id: "FIX.1406"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "tools/play_server.py check spam-in-replies passes with the real client against the stand-in"}
worker_size: "medium"
topic_plan: "self"
fast_check: "mume3d-libs TestCommandRunner"
deep_check: "tools/play_server.py check spam-in-replies"
landed: "indemma-libs:3b9f3ba41c4e 2026-12-22"
implementers: ["650beea8-1922-568e-b4e9-39c31cd8a06e", "C++ libraries review and sync"]
review: {"reviewer": "indemma-reviewer, fresh subagent of 2026-12-22", "day": "2026-12-22", "sha": "indemma-libs:3b9f3ba41c4e", "verdict": "land", "check": ["indemma-libs:TestCommandRunner", "indemma-libs:TestSpeech"], "source": "<storage>/topics/feat-715/review-second-look.md, with its section on the later commits", "landed": "indemma-libs:3b9f3ba41c4e 2026-12-22", "topic": {}, "recorded_by": "930ca363-2328-486c-9f19-35345df82498"}
closed: "2026-12-22"
---

# FIX.1406 — A line MUME sends just before or inside the answer to the client's own command is hidden, or spills the answer into the terminal
## Goal and scope
Request (user, 2026-12-21): "My BIGGEST concern is handling of the mume responses, which are ambiguous or in the spam."
Outcome: when the client sends a command by itself (`prac`, `stat`, `info`, ...), the player sees every line that is not its answer, and none of its answer, whatever else MUME says around it.
Cause: `QuietCapture` (mume3d-libs, mumetext) knows a reply only by exclusion: a line inside no tag of other traffic is the reply. MUME sends most room actions with entity tags alone, and hunger without any. e4563f9 (2026-12-19) made entity tags neutral, so such a line is hidden as well as captured. Its prompt then closes the window and the real answer goes to the terminal. A `<status>` in the answer is of unknown meaning, so that line of the answer is always shown.
Not affected: arrivals and departures, which mumexmlparser.cpp turns back into movement.
Depends on: FEAT.707 (the plan that shows it).
Constraints: the packages read from the answer (MMapper.Char.Skills and others) stay as they are. No list of spam lines: the answer is told by what the asked command answers.

Fact and owner: what a quiet reply is: `QuietCapture`, alone

## Acceptance
- An unmarked line and its prompt before the answer are shown, and the answer after them is hidden and captured.
- "You are hungry." before the answer does not end the wait for the answer.
- An unmarked line inside the answer is shown.
- No line of the practice answer is shown, its first line ("You have <status>-1</status> practice sessions left.") included.
- An answer that never comes or is not recognised hides nothing and ends by the timeout.

## Validation
- `mumeproto/tests/TestCommandRunner.cpp` in mume3d-libs: the lines above, as recorded.
- `tools/play_server.py check spam-in-replies` with the real client.

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume
Updated: 2026-12-22
Commit: none for the fix; the plan is on `feat/707-play-server` @ 19b49679ba
Implemented: nothing
Validation: seen with the real client on the stand-in, 2026-12-22 (session 20261221-233452-spam): the lamp-lighter line appears in no tab and the table lands in main; after "You are hungry." the table lands in main; the sessions line lands in main in a clean read too. The live recording of 2026-12-21 holds the same markup.
Next action: refine how each quiet command's answer is recognised (first line and rows), then fix in mume3d-libs
Blockers / unverified: not seen happening on mume.org itself

## Waits for FEAT.715, 2026-12-22

One case of FEAT.715 (one owner for the channel to MUME: which reply answers which command). No code before the user has decided that concept; tools/play_tests/spam-in-replies.txt stays as its test case.

## Released by ADR 0520, 2026-12-22

The concept is decided; this is its first step. Matching as in concept.md 1.5: words, then the empty line, then the order. pretype is switched on at login with it.

## Review 2026-12-22

Read the whole change at 61876f6f. One fault: a casting spinner inside a hidden read counted as answer text, so examine, look, exits, time or who could end with the wrong answer. Fix and test row (spinner before examine) written in worktree mume3d-libs-1406, not built or committed yet: waits for 0.3.0 to be published. Known and left: answer text that follows a tell in the same block, after a leading empty line, is shown and the read times out; nothing is hidden from the player. The spam plan spam-in-replies (MUME Testing) runs on the final SHA.

## Tested 2026-12-22

72c4300d adds the spinner fix. Library tests 32 of 32; the new row fails without the fix. Sent to MUME Testing for spam-in-replies (eight cases). Lands after FIX.1331's core half (516bdb82), on which it is built.

## Spam test with the real client, 2026-12-22

Plan spam-in-replies on the stand-in, both runs read in the raw record. Present core (`<storage>/play-server/20261222-092708-check-2948418`): lamp-lighter, stable-boy, old woman and watchman reach no tab, the hunger case and the first line of the table land in main. New core 3b9f3ba4 with client ffd87fb596 (`<storage>/play-server/20261222-093604-check-3085422`): all of those lines are in main, no row of the practice table or of `stat` is shown in any case, each reply holds only its own answer. The plan still said FAIL in four cases: it asked for main alone, and the Log takes these lines too, by its own rules (`d.s.hunger`; the lamp-lighter line has priority 0 in rule d.t.g3211 and is left out). That is the plan`s fault and is corrected there. The last case (a second read while one is out) fails on both cores: FIX.1477. Not covered by the plan: a coloured tell, a fight line, a room led into and a cut listing inside a hidden read; the library suites cover those.

## Independent review 2026-12-22 · indemma-libs:3b9f3ba41c4e · indemma-reviewer, fresh subagent of 2026-12-22

- reviewer: indemma-reviewer, fresh subagent of 2026-12-22
- day: 2026-12-22
- sha: indemma-libs:3b9f3ba41c4e
- verdict: land
- check: indemma-libs:TestCommandRunner, indemma-libs:TestSpeech
- source: <storage>/topics/feat-715/review-second-look.md, with its section on the later commits
- recorded_by: 930ca363-2328-486c-9f19-35345df82498

## Note 2026-12-22

Play test spam-in-replies on main b5ce105c27 with libraries 780a841e14, 2026-12-22 23:50, real client against the stand-in: every case of this ticket passes (arrivals and acts before, ahead of and behind the answer, hunger, another read, the first line). The plan's last case, a second read asked while one is out, fails as known: FIX.1477. Record: <storage>/play-server/20261222-235055-check-2689758.
