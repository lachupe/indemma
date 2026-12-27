---
id: "FIX.2014"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "the acceptance lines hold in a test and at the named rooms"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "9cb87fd61934", "verdict": "land", "check": ["containers_smoke"], "remaining": "none", "source": "storage/topics/bugfixing-1224b/review-independent-70.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-nobake-1227h@4cd4c055ae9c3b669374d89ec89c1d098127381b"
worktree: "mume3d-bf-2035"
stage_note: "Reviewed (70: land); waits for a gate with the next no-bake fixes."
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2035", "branch": "fix/bugfixing-nobake-1227h@4cd4c055ae9c3b669374d89ec89c1d098127381b", "started": "2026-12-27T11:17:04Z"}
---

# FIX.2014 — A container may be placed in the ends of a long prop: container_view.gd reads its radius and not its length
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- No container stands inside any part of a long prop; counted over the map before and after.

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

## Evidence

Found by the review of FIX.1931 (storage/topics/bugfixing-1224b/review-independent-53.md): container_view.gd:248 ignores a prop's length, while props and people keep clear of the whole piece through PropPlan.footprints. Example: Beorn's sleeping platform, footprint 1.5, length 9.3. Not checked whether a room with such a piece has containers.

## Independent review 2026-12-27 · 9cb87fd61934 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 9cb87fd61934
- verdict: land
- check: containers_smoke
- remaining: none
- source: storage/topics/bugfixing-1224b/review-independent-70.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
