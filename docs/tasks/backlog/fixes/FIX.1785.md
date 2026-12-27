---
id: "FIX.1785"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "119035 shows broken furniture"}
topic_plan: "self"
fast_check: "props_smoke"
deep_check: "prop_footprint_smoke"
landed: "494e43e9230d 2026-12-27"
landed_work: "8d8984495c88"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "049c22b380", "verdict": "land", "check": ["props_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-66.md", "landed": "494e43e9230d 2026-12-27", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-27"
---

# FIX.1785 — Broken wooden furniture is drawn as black rock heaps: cellar 119035 has 23 of them
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 119035 shows broken wooden furniture or timber, not rock heaps, and none under the figure.
- The other rooms with timber rubble follow the same rule, without a room list.

Capture rooms: 119035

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

2026-12-26, from FIX.1708: the reading calls the room's broken timber furniture rubble (many, littered: at least 24), and rubble is drawn as rock heaps. Whole map: timber rubble 63 items in 54 rooms, 12 of them mention furniture. Main drew 3 in 119035 only because webs filled the floor; with FIX.1708 all 23 show, one under the figure. Picture /home/aza/mume/storage/rented/results/fix-1708c-cut-with-the-rock-1226-1226-053429-2407030/pics/low_119035_225.png. Owner of the kind: the reading or the kind's look, not a room list. Best with or right after FIX.1708.

## Independent review 2026-12-26 · ac0171938617 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: ac0171938617
- verdict: land
- check: props_smoke
- remaining: landing with the branch
- source: storage/topics/bugfixing-1224b/review-independent-1784.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · 598ca39fed7a · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 598ca39fed7a
- verdict: land
- check: props_smoke
- remaining: pictures after the bake
- source: storage/topics/bugfixing-1224b/review-independent-1784.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · ff462a65b175 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: ff462a65b175
- verdict: land
- check: props_smoke
- remaining: needs the bake
- source: storage/topics/bugfixing-1224b/review-independent-1784.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-27 · 494e43e923 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 494e43e923
- verdict: land
- check: props_smoke
- remaining: timber heaps seen on the baked main
- source: storage/topics/bugfixing-1224b/review-independent-66.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Pictures on main 27 Dec

119035 north and south: the broken furniture is timber, no black rock heaps. (main 049c22b380, storage/topics/bugfixing-1224b/seen-close-3.png; seen by the session Bugfixing.)

## Independent review 2026-12-27 · 049c22b380 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 049c22b380
- verdict: land
- check: props_smoke
- source: storage/topics/bugfixing-1224b/review-independent-66.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
