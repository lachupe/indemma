---
id: "FIX.2057"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "the dry run and the test hold the acceptance lines"}
topic_plan: "self"
fast_check: "tests/test_side_compose.py"
deep_check: "landing gate"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "2998efb3ba98", "verdict": "land", "check": ["test_built_frames.py"], "remaining": "the bake; pictures of 115013, 11336 west, 116797 north", "source": "storage/topics/bugfixing-1224b/review-independent-105.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-bake-1229k@e54702266c1d35946b26b29a1982da910069d18c"
worktree: "mume3d-bf-2029"
stage_note: "trial bake and gate passed on the same tree; bake 13:00"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2029", "branch": "fix/bugfixing-bake-1229k@e54702266c1d35946b26b29a1982da910069d18c", "started": "2026-12-29T09:01:13Z"}
---

# FIX.2057 — Side words: a sentence about elsewhere hides the room's own railing (115013), and six wordings about far things still choose an edge
## Goal and scope

Request: found by the review of FIX.1917 (storage/topics/bugfixing-1224b/review-independent-72.md). Code: battlements.edge_named(), side_words.side_sentences().
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 115013's own steel railing is read on all four sides: words about elsewhere are dropped by clause, not by sentence ("below you can see" is no place elsewhere).
- 12657, 434, 439, 11336, 116797 and 117402 take no edge from something seen far off or from tree stumps.
- A dry run over all sides, ground rooms included, lists every changed side, and each is right by its words.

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

## Independent review 2026-12-27 · 6a966888c8f8 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 6a966888c8f8
- verdict: hold
- check: test_side_compose.py
- remaining: side_sentences() must drop by clause instead of the 'below you can see' exception; join battlements.py edge_named() with FIX.2048's cure.
- source: storage/topics/bugfixing-1224b/review-independent-89.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-28 · daf4c1501ad2 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: daf4c1501ad2
- verdict: land
- check: test_side_compose.py
- remaining: The join with edge_named() of FIX.2048 (its own look and gate), the bake, then a look at 115013, 11336 west and 116797 north.
- source: storage/topics/bugfixing-1224b/review-independent-94.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-28 · 2998efb3ba98 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 2998efb3ba98
- verdict: land
- check: test_built_frames.py
- remaining: the bake; pictures of 115013, 11336 west, 116797 north
- source: storage/topics/bugfixing-1224b/review-independent-105.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
