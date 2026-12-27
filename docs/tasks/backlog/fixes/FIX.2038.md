---
id: "FIX.2038"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "the acceptance lines hold in far_levels_smoke"}
topic_plan: "self"
fast_check: "check_long_parts red before the cure"
deep_check: "landing gate"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "0ddd342fa154", "verdict": "land", "check": ["far_levels_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-73.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-nobake-1227h@a6550ae3f106aac907f9aac8187e6bd873f91df2"
worktree: "mume3d-bf-1784"
stage_note: "Reviewed (73, LAND); no bake; waits for the gate of the no-bake branch."
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1784", "branch": "fix/bugfixing-nobake-1227h@a6550ae3f106aac907f9aac8187e6bd873f91df2", "started": "2026-12-27T12:07:56Z"}
requests: []
dropped_requests: ["FIX.1964"]
---

# FIX.2038 — Far models lose their long thin parts: door braces, edge strips, door width
## Goal and scope

Request: found while looking for the cause of FIX.1964.
Outcome: FarLevels.clustered() removes every triangle of a part thinner than the level's cell and still offers the level, so far doors lose braces and width. A part longer than the cell is carried over from the last kept level. Findings: storage/topics/bugfixing-1224b/1964-findings.md.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- No far level loses a part that is longer than its cell; a test is red without the cure.
- Models left without any far level are printed by name and held to a small share of those checked.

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

## Independent review 2026-12-27 · 54e45293eac3 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 54e45293eac3
- verdict: hold
- check: far_levels_smoke
- remaining: the test must name and cap the models left without a far level; own trailer
- source: storage/topics/bugfixing-1224b/review-independent-65.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-27 · 0ddd342fa154 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 0ddd342fa154
- verdict: land
- check: far_levels_smoke
- source: storage/topics/bugfixing-1224b/review-independent-73.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Request link 2026-12-27

only quoted: the flicker at 123232 is FIX.1964 and stays open (requests none. dropped FIX.1964, which held camera in room 123232 at 1232:15.79:222.65:0:45.8)
