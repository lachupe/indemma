---
id: "FIX.1958"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "no lava point above its room's lava level, counted over all lava rooms, and 116587 and 96690 by picture"}
topic_plan: "self"
fast_check: "the new test of the cure"
deep_check: "pictures of 116587, 96690, 116597"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "be169b71ccfb", "verdict": "land", "check": ["lava_smoke"], "remaining": "Rerun lava_smoke without 1937.", "source": "storage/topics/bugfixing-1224b/review-independent-38.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-joint-1227p@81368e9a0b322b86dfcb18dac594feb23973d601"
worktree: "mume3d-bf-935"
stage_note: "joint branch, needs bake"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-935", "branch": "fix/bugfixing-joint-1227p@81368e9a0b322b86dfcb18dac594feb23973d601", "started": "2026-12-27T01:37:41Z"}
---

# FIX.1958 — Moria: the lava climbs the stairs of a lava room and shows between the steps (116587, 96690, 116597)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Lava lies level in its room; none shows between or over the steps of a stair, or rises along a ramp or bank.
- Counted over all lava rooms, before and after; the stairs themselves stay as they are.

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

## Origin, 2026-12-26

Seen in the pictures of FIX.1937: storage/topics/bugfixing-1224b/seen-1937/sheet.png (before and after alike). 37885 without lava shows the same stair whole.

## Independent review 2026-12-26 · be169b71ccfb · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: be169b71ccfb
- verdict: land
- check: lava_smoke
- remaining: Rerun lava_smoke without 1937.
- source: storage/topics/bugfixing-1224b/review-independent-38.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
