---
id: "FIX.1776"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "way_models_walk_smoke judges the front and the walk ends at the leaf"}
topic_plan: "self"
fast_check: "way_models_walk_smoke"
deep_check: "test_way_window_gates.py"
landed: "4dd0aab5ce8a 2026-12-26"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "5258680976", "verdict": "land", "check": ["way_models_walk_smoke"], "remaining": "one walk seen in the game", "source": "storage/topics/bugfixing-1224b/review-independent-66.md", "landed": "4dd0aab5ce8a 2026-12-26", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1776 — At 13 house fronts whose door stands to one side the figure walks to the side's middle, up to 5 m beside the door
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- At every house front whose door stands to one side the figure walks to the drawn door, not to the side's middle.
- way_models_walk_smoke judges these fronts too, and fails when a further front is excused.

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

2026-12-26, from the independent review of FIX.1748: fronts with stood=side are skipped by the walk check and walk to 0.00 while the door is 0.7 to 5.2 aside. The list is in storage/topics/bugfixing-1224b/review-independent-1748b.md. Read by the reviewer from code and baked data, not seen in the game.

## Decisions and evidence

2026-12-26, from the last review of FIX.1748: way_models_walk_smoke excuses a front past the side's corner when the side draws an opening of its own at the walk's point (today 21821 north and 3268 south, both seen). A misplaced model on a side with an ordinary fence gap would be excused too, only printed. Cure with this ticket: fail when a further front is excused, proven with a front moved on a side that has an opening (storage/topics/bugfixing-1224b/review-independent-1748d.md).

## Independent review 2026-12-26 · 525868097611 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 525868097611
- verdict: land
- check: way_models_walk_smoke
- remaining: landing; after nb1226 check 105226, 8020 and 8344; see one walk in the game
- source: storage/topics/bugfixing-1224b/review-independent-1776.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-27 · 5258680976 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 5258680976
- verdict: land
- check: way_models_walk_smoke
- remaining: one walk seen in the game
- source: storage/topics/bugfixing-1224b/review-independent-66.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
