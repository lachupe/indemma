---
id: "FIX.1657"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bug fixes"
verification: {"scenario": "Layout and plots give one answer to whether a room is a building"}
topic_plan: "self"
fast_check: "a rule test on a made-up roofed legend home"
deep_check: "whole-map count of differences is 0; 110127 after the bake"
stage: "handed-over"
branch: "fix/1657-one-building-fact-1224@e26829f64b2e5955037935f0015a5c1001113be0"
worktree: "mume3d-bf-1657"
stage_note: "ready; must land with a bake"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bug fixes", "machine": "archalpha", "worktree": "mume3d-bf-1657", "branch": "fix/1657-one-building-fact-1224@e26829f64b2e5955037935f0015a5c1001113be0", "started": "2026-12-24T21:06:19Z"}
implementers: ["Bug fixes", "Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "indemma-fixer subagent a8ce4e52be0816a61"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "e26829f64b", "verdict": "land", "check": ["test_plots.py"], "source": "storage/topics/bugfixing-1224b/review-independent-1657.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
---

# FIX.1657 — The edge table plans a house on a room the layout counts as no building (110127)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- One owner says whether a room is a building; the layout and the plots both ask it, and the other rule is deleted.
- Over the whole map the two never differ.
- 110127 is drawn as a stone hall, not as a cave.

## Validation

- A rule test on a made-up roofed legend home with an underground sky reading; the whole-map count; 110127 after the bake.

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

## Found after nb1233's bake, 24 December 2026

Request: found by House kit. Arvegil's Stone Hall 110127 (legend home on Arnor Lane, Fornost) has look_sky underground (readings_skies.json), so world.encloses() says it is no building and the layout makes no building key; bake/edges/plots.py still plans a house for it, since legend homes are always taken as roofed. The game now takes the plan as the building (register_planned_home, fix/nb1233-house-reds-1224). Outcome: one owner says whether a room is a building, for the layout and the plots alike, and the hall inside is drawn as a stone hall, not a cave. Needs a bake from the room facts on.

## Also to check, 2026-12-24

The east door of 110127: a bare plank leaf in an opening much too large for it, dark void behind (f110127-eyes.png in storage/topics/feat-633/review-43/claude-1221/after-bake-1224/). Cure or file it with this ticket.

## Independent review 2026-12-24 · e26829f64b2e · Bug fixes session (main), judged; the worker built

- reviewer: Bug fixes session (main), judged; the worker built
- day: 2026-12-24
- sha: e26829f64b2e
- verdict: land
- check: test_plots.py
- source: storage/topics/bugfixing-1224b/1657-findings.md, 2026-12-24
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-25 · e26829f64b · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: e26829f64b
- verdict: land
- check: test_plots.py
- source: storage/topics/bugfixing-1224b/review-independent-1657.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
