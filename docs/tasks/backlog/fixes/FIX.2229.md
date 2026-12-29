---
id: "FIX.2229"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Hardening"
track: "Hardening"
verification: {"scenario": "A plain world line beside a quiet look's answer shows in the Transcript and is not part of the answer"}
topic_plan: "self"
fast_check: "TestTradeLines"
deep_check: "ctest of indemma-libs"
review: {"reviewer": "indemma-reviewer (fresh agent)", "day": "2026-12-29", "sha": "indemma-libs:df73a9e78b04", "verdict": "land", "check": ["indemma-libs:TestTradeLines"], "source": "storage/tmp/hardening/review-2229.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening"]
stage: "handed-over"
branch: "fix/2229-quiet-world-lines-1229@df73a9e78b046c496beb16cfedbbe672c2c17e22"
worktree: "indemma-libs-2229"
assignment: {"session": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "name": "Hardening", "machine": "archalpha", "worktree": "indemma-libs-2229", "branch": "fix/2229-quiet-world-lines-1229@df73a9e78b046c496beb16cfedbbe672c2c17e22", "started": "2026-12-29T02:31:27Z"}
---

# FIX.2229 — An unmarked line of the world in the same block as a quiet read's answer is taken as part of the answer and not shown
## Goal and scope

Request: found by the review of FEAT.874 (storage/topics/bugfixing-1224b/review-independent-124.md, by reading), 28 Dec.
Outcome: a line of the world is never hidden with the answer of an automatic read.
Measured: MMapper's quiet capture shows tells, marked attacks, movement and what the fight reader knows. A plain line without marks in the same block as a look's answer goes with the answer. The mechanism is old; since FEAT.874 the collector's looks, the most frequent sender, use it. Needs a settled room, no fight and 2 s without typing; the option of FEAT.874 shows the line.
Not known: which lines of MUME come unmarked (a door may be one).
Constraints: the cure belongs in the library (indemma-libs).
Also: LiveCapture's session log has no "> examine" line for the collector's looks, and look and examine wishlist entries do not open for them.

## Acceptance

- A test feeds an unmarked world line inside a quiet look's block; it shows in the Transcript and does not count as part of the answer.
- The collector's looks reach LiveCapture's command record as before FEAT.874, or it is written down why not.

## Validation

A library test red before the cure, auto_transcript_smoke, and the live log of one session.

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

## Note 2026-12-29

Acceptance 2, why the collector's looks stay out of the client's command record: ExamineCapture.command_sent() counts one prompt to come per command and pairs answers with looks by that count. A quiet read's prompt is hidden and never reaches the client's output, so a recorded quiet look would hand the next typed look's answer to the wrong target. The answer of a quiet look reaches the collector by the reply package instead. Known limit of acceptance 1: a world line that no reader of the library knows is still taken with the answer.

## Independent review 2026-12-29 · indemma-libs:df73a9e78b04 · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- day: 2026-12-29
- sha: indemma-libs:df73a9e78b04
- verdict: land
- check: indemma-libs:TestTradeLines
- source: storage/tmp/hardening/review-2229.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Note 2026-12-29

Live test 2026-12-29 (board 7b4cdec17455), about 4 minutes, incomplete: no world line was missing from the Transcript, but no automatic look ran, so the cure was not exercised live. The unit tests stand; a live proof is still open.
