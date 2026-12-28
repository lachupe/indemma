---
id: "BAKE.176"
kind: "bake"
status: "done"
priority: "P3"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A hand spot in a side passage is refused in words that say so, and ways left overlapping are reported"}
topic_plan: "self"
fast_check: "rule tests on the FIX.1355 fixture"
deep_check: "quick gate"
landed: "6eaedb30716a 2026-12-26"
landed_work: "c3415e17a2b6"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "1d3cf08ac788", "verdict": "land", "check": ["test_way_told.py"], "remaining": "the six crowded rooms are BAKE.206", "source": "storage/topics/bugfixing-1224b/review-independent-979.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "6eaedb30716a 2026-12-26"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# BAKE.176 — Hand-placed way in a passage: wrong refusal words, silent overlap
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A way placed by hand in a side passage is refused in words that say its spot lies in the passage.
- Two ways that well_ways.arrange() leaves overlapping are reported by name.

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

## Cause and acceptance

Cause: (a) a way placed by hand in a side passage (e.g. exit:down at (4.2, 4.2) on the FIX.1355 test fixture) is refused by way_refusals.refused() with 'no corner is free of it' although (2.4, -4.2) is free; the words should say the hand's spot lies in the passage (a way into a hand-made space has one spot and no other corner, same case by reading). (b) well_ways.arrange() (called at placed_ways.py:301) finding no free slot leaves two ways overlapping and tells nobody; older silence, no live case. Acceptance: a test with a hand-placed way in a passage gets a refusal naming the passage; a well with no free slot refuses or tells (fault.tell), by a test red on today's code. Source: checks/morning/REVIEW-STAIRS.md, SECOND LOOK 'Proved' 4 and 'By reading' 4. Related: FIX.1355.

## Independent review 2026-12-25 · 1d3cf08ac788 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 1d3cf08ac788
- verdict: land
- check: test_way_told.py
- remaining: the six crowded rooms are BAKE.206
- source: storage/topics/bugfixing-1224b/review-independent-979.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
