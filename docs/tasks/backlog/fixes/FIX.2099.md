---
id: "FIX.2099"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the before and after list of the fall groups"}
topic_plan: "self"
fast_check: "tests/test_falls.py"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "e54702266c1d 2026-12-29"
landed_work: "e54702266c1d"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "798451b8eb", "verdict": "land", "check": ["test_falls.py"], "remaining": "Next bake; needs a changelog line or a reason for none; 7136 has no floor below it afterwards.", "source": "storage/topics/bugfixing-1224b/review-independent-90.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "e54702266c1d 2026-12-29"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2099 — Falls: the floor below a fall is found by a shared name word, not by height (7136 Roaring Waterfall takes 7058, which lies above it)
## Goal and scope

Request: found by review 82 of FIX.2046 (storage/topics/bugfixing-1224b/review-independent-82.md). Harmless today: 7135, 7136 and 7058 are set by hand (HS.74, HS.898, HS.61). Code: bake/water/falls.py.
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- falls.fall_groups() takes as the floor below only a room that lies below the fall's lip; 7136 no longer names 7058.
- Every fall group of the map is listed before and after; a changed one is right by its rooms' words and heights.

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

## Independent review 2026-12-28 · 798451b8eb · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 798451b8eb
- verdict: land
- check: test_falls.py
- remaining: Next bake; needs a changelog line or a reason for none; 7136 has no floor below it afterwards.
- source: storage/topics/bugfixing-1224b/review-independent-90.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
