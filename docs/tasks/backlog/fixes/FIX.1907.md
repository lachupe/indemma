---
id: "FIX.1907"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "117725 east and 117726 east closed from the lower floor up, no side walled twice, counted over the map"}
topic_plan: "self"
fast_check: "the new test of the cure"
deep_check: "pictures after the bake"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "f236545866e1 2026-12-27"
landed_work: "81368e9a0b32"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "7e37e9de8a1d", "verdict": "land", "check": ["test_side_kits.py"], "remaining": "after the bake: 117725 E, 117726 E, 117679 S and the corners there", "source": "storage/topics/bugfixing-1224b/review-independent-40.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "f236545866e1 2026-12-27"}
stage: "live"
stage_note: "Missing to close: the rest of the work: after the bake: 117725 E, 117726 E, 117679 S and the corners there; a review of what landed (16 commit(s) with changes after the judged 7e37e9de8a1d) \u00b7 planned: scenario \u00b7 117725 east and 117726 east closed from the lower floor up, no side walled twice, counted over the map"
---

# FIX.1907 — Above ground a higher room's wall ends over the lower floor and leaves a see-through strip (117725 east, 117726 east)
## Goal and scope

Outcome: see the title and the evidence below.
Constraints: cured at the cause, for every place it affects; no room list; closed comes from the exits only.

## Acceptance

- 117725 east and 117726 east are closed from the lower floor up.
- No side that is already walled gets a second wall.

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

Cause B of FIX.1791 (storage/topics/bugfixing-1224b/1791-findings.md): foot_course leaves out everything above ground. Do not just remove that filter: it would lay 827 stretches on 320 sides, many already walled. First find the one owner of 'another layer already walls this side above ground'. Seen in pictures by Bugfixing: strips to see through and earth patches under the wall. Needs a bake.

## Independent review 2026-12-27 · 7e37e9de8a1d · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 7e37e9de8a1d
- verdict: land
- check: test_side_kits.py
- remaining: after the bake: 117725 E, 117726 E, 117679 S and the corners there
- source: storage/topics/bugfixing-1224b/review-independent-40.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
