---
id: "FIX.2048"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing laptop"
verification: {"measurement": "list over the whole map before and after"}
topic_plan: "self"
fast_check: "rule test of the cure"
deep_check: "landing gate"
review: {"reviewer": "fresh Opus subagent", "model": "opus", "day": "2026-12-27", "sha": "7b676cd0cf", "verdict": "land", "check": ["test_built_frames.py"], "source": "<storage>/bugfix-1226/2048-findings.md", "topic": {}, "recorded_by": "a56baaac-bcaf-4ac6-850e-4e4f6c8c03c0"}
implementers: ["9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing laptop", "Sonnet 5.6 session"]
stage: "handed-over"
branch: "fix/bugfixing-laptop-1227m@70cbfd784cc6d0427b7925e8f9a3d0db739f6be2"
worktree: "mume3d"
assignment: {"session": "9a7686a1-03f3-4834-8fb2-e72fd2753a33", "name": "Bugfixing laptop", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d", "branch": "fix/bugfixing-laptop-1227m@70cbfd784cc6d0427b7925e8f9a3d0db739f6be2", "started": "2026-12-27T22:47:50Z"}
---

# FIX.2048 — Rocks and bushes at the edge of six platforms: a tower top, three tree platforms and two ship decks
## Goal and scope

Request: split from FIX.1917. 13663, 111024, 111030, 17201, 1840, 1843 stand on something built, but no reading or hand row says what a room stands on, so the rule for rooms over another room does not reach them. Their words are in storage/topics/bugfixing-1224b/1917-findings.md.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A record says what these rooms stand on, each with the words that prove it, and the one rule of FIX.1917 reads it.
- No rock or bush stands at the edge of the six platforms.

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

## Note 2026-12-27

fix/hand-records-1227 f05d01afb5: the record (stands_on, from the reading's quoted stance) reaches the roof rule. Before/after list over the whole map and what to look at after the bake: storage/bugfix-1226/2048-findings.md. Counted from the rule and data, no bake yet.

## Independent review 2026-12-27 · fee30017ebe9 · fresh Opus subagent

- reviewer: fresh Opus subagent
- model: opus
- day: 2026-12-27
- sha: fee30017ebe9
- verdict: land
- check: test_built_frames.py, test_readings_place.py
- remaining: the bake, then a look at the six rooms, 98882, 115618, 13241, 118069 and 14411; roofed treehouses 111024, 111030, 17201 take a rail where their words describe walls
- source: subagent review of fix/hand-records-1227, 2026-12-27: HOLD at 9e6d58161d, LAND at f05d01afb5 and fee30017eb
- recorded_by: a56baaac-bcaf-4ac6-850e-4e4f6c8c03c0

## Independent review 2026-12-27 · 7b676cd0cf · fresh Opus subagent

- reviewer: fresh Opus subagent
- model: opus
- day: 2026-12-27
- sha: 7b676cd0cf
- verdict: land
- check: test_built_frames.py
- source: <storage>/bugfix-1226/2048-findings.md
- recorded_by: a56baaac-bcaf-4ac6-850e-4e4f6c8c03c0

## Note 2026-12-27

Second round at 7b676cd0cf on fix/hand-records-1227: the edge follows the words; re-review LAND. Findings in storage/bugfix-1226/2048-findings.md.
