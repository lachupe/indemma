---
id: "FIX.2383"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The 13 ways stand where their hinge side puts them"}
topic_plan: "self"
fast_check: "gate_unknown_beyond_smoke"
deep_check: "landing gate"
track: "Bugfixing"
requests: []
dropped_requests: ["FIX.2370"]
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "a8541f0a6bf5 2026-12-30"
landed_work: "26c881f1725a"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "f95e739e3d01", "verdict": "land", "check": ["gate_unknown_beyond_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-182.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "a8541f0a6bf5 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2383 — Cloths and two growths hung from the other side of a way still stand a little off
## Goal and scope

Request: left over from FIX.2370, review 177 of 2026-12-30. Seen while the room of the hinge side is not drawn.
11 cloths stand up to 0.90 m off (by reading: way_looks.gd:606 takes the wall faces of the standing room in the hinge's frame).
The boulder of 118891 east, seen from 119205, is fitted to the near cave opening (1.5 m deeper); the thicket of 113321 east by 0.21 m.
Six hidden boulders set back by up to 1.75 m are meant so and stay.
Outcome: these stand where the hinge side would put them.

## Acceptance

- The census of FIX.2370 (560 ways) counts none of the 13 as wrong in size or place; a check red before the cure.
Capture rooms: 119205, 113331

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

30 Dec, correction: the six hidden boulders are NOT set back on purpose. The side their rubble faces is read from the standing room but used in the hinge's frame, so they stand mirrored through the wall. They are cured with this ticket. The other 13 ways are cured on fix/2383-hung-cloths-1230 @ d59d80d8fa (census 19 wrong before, 6 after).

## Independent review 2026-12-30 · f95e739e3d01 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: f95e739e3d01
- verdict: land
- check: gate_unknown_beyond_smoke
- source: storage/topics/bugfixing-1224b/review-independent-182.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

Review 182 (30 Dec): LAND. The census holds 681 ways: 560 were measured (19 stood wrong before, 0 after) and 121 were skipped as alike, so the 19 counts only the measured ones; the cure is by rule and covers the rest. The six boulders were mirrored through the wall, not set back on purpose as review 177 said. Not done here: the opened rubble pile still reads the standing view's room (rubble_look.gd), and the time of a reseat was not measured. Taken into fix/bugfixing-nobake-1230d as a8541f0a6b.

## Request link 2026-12-30

FIX.2370 is only quoted: this fault was found while that one was cured (requests none. dropped FIX.2370, which held requests of its own that are not settled there)

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
