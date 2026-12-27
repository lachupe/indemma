---
id: "FIX.1947"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "no whole ceiling under a roof that is gone, counted over all rooms, and 9714 and 9169 by picture"}
topic_plan: "self"
fast_check: "the new test of the cure"
deep_check: "pictures of 9714 and 9169"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "4a96729d65a8", "verdict": "land", "check": ["roofless_ceiling_smoke"], "remaining": "A green landing gate.", "source": "storage/topics/bugfixing-1224b/review-independent-36.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-joint-1227p@81368e9a0b322b86dfcb18dac594feb23973d601"
worktree: "mume3d-bf-1782"
stage_note: "joint branch, needs bake"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1782", "branch": "fix/bugfixing-joint-1227p@81368e9a0b322b86dfcb18dac594feb23973d601", "started": "2026-12-27T01:37:31Z"}
---

# FIX.1947 — Inside a ruin whose roof is gone a whole plank ceiling is drawn (9714, 9169)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Seen from inside, a roofed room whose roof is gone (fact house.roof_state) has the sky over it and no whole ceiling; holed and half show what their words leave.
- Counted over all rooms whose roof is gone, holed or half, before and after.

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

Seen in the pictures of FIX.1929: storage/topics/bugfixing-1224b/seen-1929/sheet.png. src/runtime/rooms/room_ceiling.gd reads no roof state; fact house.ruin says the lid of a named ruin is dropped.

## Independent review 2026-12-26 · 4a96729d65a8 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 4a96729d65a8
- verdict: land
- check: roofless_ceiling_smoke
- remaining: A green landing gate.
- source: storage/topics/bugfixing-1224b/review-independent-36.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
