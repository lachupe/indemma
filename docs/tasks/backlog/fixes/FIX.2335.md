---
id: "FIX.2335"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"scenario": "A look typed after an unanswered automatic examine shows whole"}
topic_plan: "self"
fast_check: "a library test red before"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "in-progress"
branch: "fix/quiet-rest-1229"
worktree: "mume3d-bf-1776"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1776", "branch": "fix/quiet-rest-1229", "started": "2026-12-29T15:38:15Z"}
---

# FIX.2335 — A look typed right after an unanswered automatic examine is hidden from the Transcript
## Goal and scope

Request: found by the independent review of FIX.2290 (review 162), 2026-12-29.
Outcome: a room display the player asked for always shows, also when the automatic examine before it was refused or never answered.
Two sequences lose it, both only within the 5 s of the automatic read (indemma-libs fix/2290-quiet-room-1229 @ 1af68f39c3):
- the automatic examine is never answered and the player types look (QuietCapture.cpp:453, :561; CommandRunner.cpp:1159);
- blind: an arrival line comes before the refusal in one block, sight returns, the player types look (QuietCapture.cpp:438, :562).
Map, events and MMapper's log still get the display. Library ticket (indemma-libs).
Depends on: FIX.2290
Constraints: the cure must not bring FIX.2290 back when a look is typed right after ours.

## Acceptance

- Both sequences show the typed look once and whole.
- FIX.2290's own test (TestQuietRoom) stays green.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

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

## Decisions and evidence

29 Dec: the blind and asleep case is cured (indemma-libs fix/quiet-rest-1229 @ 504f78f5d1, in review 164). The case of an examine that is never answered is left: the bytes are the same as in a normal answer. Bugfixing decided against a marker command behind every automatic read (more traffic to the server for one rare lost look; typing look again shows it).

## Decisions and evidence

29 Dec: independent reviews 162, 164 and 165: LAND for the one library branch indemma-libs fix/quiet-rest-1229 @ 0a6c00395f4257df67547957c45dc54a4df58cc0 (library main 59e58cf merged, suite 41 of 41, storage/rented/results/main-1229-165727-3234626). Live check ordered from Live testing (f2b3fbf8ccd2, ae92c168b4ea).
