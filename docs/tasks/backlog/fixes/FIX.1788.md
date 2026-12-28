---
id: "FIX.1788"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "no step over the face step behind a water bank, counted over the map"}
topic_plan: "self"
fast_check: "the new test of the cure"
deep_check: "pictures of 116680 south and two others"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "f236545866e1 2026-12-27"
landed_work: "81368e9a0b32"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "077862c6da7f", "verdict": "land", "check": ["test_water_bake.py"], "remaining": "after the bake: read steeper, measure the 17 sides again, picture of 116680 south", "source": "storage/topics/bugfixing-1224b/review-independent-30.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "f236545866e1 2026-12-27"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1788 — 17 water banks keep a step of 2.4 to 4 m behind them because the dry room is too small, 116680 south first
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Behind a water bank the land rises without an upright step over the face step; no shards or needles.
- The 17 sides are measured again on the nb1226/nr1614 world, and every side with the same cause is cured by one rule.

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

2026-12-26, left over from FIX.1773 (1773-findings.md): 116680s 4.0; 12906e 3.0; 3279s 12830s 14014s 14685s 15666w 17244s 2.7; 4985e 118797e 2.6; 259e 8552e 20716e 118357s 110809e (climb) 114951n (beside a way) 2.5; 12809e 2.4. Look at them after FIX.1773's bake first.

## Independent review 2026-12-26 · 077862c6da7f · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 077862c6da7f
- verdict: land
- check: test_water_bake.py
- remaining: after the bake: read steeper, measure the 17 sides again, picture of 116680 south
- source: storage/topics/bugfixing-1224b/review-independent-30.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
