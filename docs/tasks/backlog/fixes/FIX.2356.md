---
id: "FIX.2356"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"scenario": "the nearer room is built first in a shared test process"}
topic_plan: "self"
fast_check: "room_ladder_smoke"
deep_check: "landing gate"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "b3043ab402c5", "verdict": "land", "check": ["room_ladder_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-174.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-nobake-1230b@9f91290b0a373dc6a2d3244a2ecbabd80042bf59"
worktree: "mume3d-bf-2311"
stage_note: "In the no-bake branch, landing gate green; PLEASE LAND sent 2026-12-30"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2311", "branch": "fix/bugfixing-nobake-1230b@9f91290b0a373dc6a2d3244a2ecbabd80042bf59", "started": "2026-12-30T02:09:01Z"}
---

# FIX.2356 — A farther room can overtake a nearer one while the land fills (room_ladder_smoke red in full gates)
## Goal and scope

Request: Orga Small, 2026-12-29: room_ladder_smoke failed twice in full rented gates of integration/nonbake-1229g ("nearest first (ADR 0317) ... 67 before 89") and passes alone; find out whether it is a real order fault under load or a timing flaw in the test.
Outcome: it is known which of the two it is; the game builds the nearer room first wherever it can, and the check is red only for a real fault.
Depends on: none
Constraints: not for the landing of 29 Dec. The check is not loosened to make it green: if waiting for a worker thread is a permitted reason to go on with the next room, the check names that reason and still fails for any other.

## Acceptance

- The reason of "67 before 89" is shown by a log line of the ladder in a red run (which rung, what room 89 waited for), not by reading alone.
- Ten runs in one process with the tests that ran before it in the red gates: green after, at least one red before.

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

29 Dec, first look: red only when the test shared a process with others (2 of 4 such runs: integration-nonbake-1229g-1229-203742-1482983 and -222655-2753509; green -204719-1597745 and fix-bugfixing-nobake-1229s-1229-192714-412020), 0 of 6 alone. _props_view() in room_ladder.gd skips a nearer room that waits for faces, a deck or web seats from a worker thread, so a farther one goes on. The same pair both times speaks against pure chance. The PERF.308 commits (e82d008a03 and after) came later than the first red.

## Decisions and evidence

29 Dec, through Orga Small: the user wants this investigated and suspects the frame-budget change of PERF.308 (49eeb86da9). The first red (4f63dac24e) is without PERF.308; it is measured with and without it.

## Independent review 2026-12-30 · b3043ab402c5 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: b3043ab402c5
- verdict: land
- check: room_ladder_smoke
- source: storage/topics/bugfixing-1224b/review-independent-174.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
