---
id: "FIX.1948"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "no tent has stone walls or a plank ceiling inside, counted over all tents, and 18795 by picture"}
topic_plan: "self"
fast_check: "the new test of the cure"
deep_check: "picture of 18795"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "4a96729d65a8", "verdict": "land", "check": ["test_readings_materials.py"], "remaining": "Look inside 18795 13765 1585 113430 after the bake.", "source": "storage/topics/bugfixing-1224b/review-independent-36.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-joint-1227p@81368e9a0b322b86dfcb18dac594feb23973d601"
worktree: "mume3d-bf-1782"
stage_note: "joint branch, needs bake"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1782", "branch": "fix/bugfixing-joint-1227p@81368e9a0b322b86dfcb18dac594feb23973d601", "started": "2026-12-27T01:37:36Z"}
---

# FIX.1948 — A large tent (18795) is drawn inside with stone walls and a plank ceiling
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Inside a tent the walls and the roof are cloth, as the tent's own words say; no stone wall and no plank ceiling.
- All tents of the map are counted, before and after.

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

Seen in the pictures of FIX.1929: storage/topics/bugfixing-1224b/seen-1929/sheet.png.

## Independent review 2026-12-26 · 4a96729d65a8 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 4a96729d65a8
- verdict: land
- check: test_readings_materials.py
- remaining: Look inside 18795 13765 1585 113430 after the bake.
- source: storage/topics/bugfixing-1224b/review-independent-36.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
