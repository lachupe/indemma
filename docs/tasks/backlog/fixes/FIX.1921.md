---
id: "FIX.1921"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "no drawn pair leaf is narrower than its opening, counted over the map"}
topic_plan: "self"
fast_check: "the new test of the cure"
deep_check: "pictures of 111187 and 111188 north"
stage: "in-progress"
branch: "fix/1754-rest-1226"
worktree: "mume3d-bf-1784"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1784", "branch": "fix/1754-rest-1226", "started": "2026-12-26T18:23:38Z"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "b4b213a6cc2f", "verdict": "land", "check": ["door_leaf_fit_smoke"], "remaining": "one picture of a formerly too wide arch", "source": "storage/topics/bugfixing-1224b/review-independent-44.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
---

# FIX.1921 — 111187 north: the elven door leaf is half as wide as its pointed arch, bare stone blocks show on both sides of it
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- At 111187 and 111188 north the shut leaves fill their arch; open, they stand at its jambs.
- Every pair leaf narrower than its opening is counted, before and after, and cured by one rule.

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

## Seen

2026-12-26, world of nb1226 (main b067bc51a2), eye level, picture storage/rented/results/tmp-bf-nobake-on-main-1226-1226-161929-4133904/pics/b111187.png. The arch and the ceiling (FIX.1702) look right. Related: FIX.922 (leaf and opening from two deciders, done), so check why it does not hold here and count the other elven ways alike. Cause not looked into.

## Seen in the new world

111188 north has the same narrow leaf in the same arch, and a white panelled wall or pillar piece hangs in front of the upper two thirds of the door, ending in the air (storage/rented/results/tmp-bf-nobake-on-main-1226-1226-163609-247617/pics/b111188_0.png). Find out what draws it; it may be a fault of its own.

## Independent review 2026-12-27 · b4b213a6cc2f · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: b4b213a6cc2f
- verdict: land
- check: door_leaf_fit_smoke
- remaining: one picture of a formerly too wide arch
- source: storage/topics/bugfixing-1224b/review-independent-44.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Superseded 2026-12-27

The same cure is already in the running bake package (FIX.1925, edadf211ba, LocalSpaceRoot.unstretch_by turns the ways back). Ours (358d7582f9) must NOT land as well, or ways are turned back twice. Not in fix/bugfixing-joint-1227p. After that package lands look at 111187 north and 111188 north; tests/door_leaf_fit_smoke.gd on fix/1754-rest-1226 may be reused.
