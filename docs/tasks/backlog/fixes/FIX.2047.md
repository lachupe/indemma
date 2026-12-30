---
id: "FIX.2047"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "One room inside a cave mouth the sky seen through the neighbour's way out is the real sky"}
topic_plan: "self"
fast_check: "outdoor_ways_rule_smoke"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "3ace6e436dd9 2026-12-30"
landed_work: "20e4c526b1bc"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "135f814cf5b6", "verdict": "land", "check": ["outdoor_ways_rule_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-178.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "3ace6e436dd9 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2047 — 91 underground rooms one room behind a cave mouth show a dim patch of sky mixed with rock through the far opening
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- In a room one behind a mouth, the sky seen through the neighbour's open way out is the real sky (8137 east), by the OutdoorWays rule.
- The room's own light, sun and cover stay as they are; a shut or hidden way shows no sky.
- Capture rooms: 8137, 7918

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

## Left over from FIX.1997

2026-12-27. Counted by Bugfixing (storage/topics/bugfixing-1224b/1997-findings.md on arch): 91 rooms one room behind the mouth keep about 24 % sky in the background, and 2976, 18381, 37498 about 70 %. Looked at by our caves session: from 1501 west only rock is in view, in other sample rooms a dim patch shows through a far opening, so it is minor. Do not turn the background black: 86 of them would then look black through the neighbour's lit mouth (7918 south, 8137 east). Wanted: what is seen through the neighbour's mouth is the real sky, by the same rule as FIX.1997 (OutdoorWays).

## Decisions and evidence

30 Dec: cure @ 4753cc830c, 57 rooms gain the real sky, 14 only through a door. Judged by Bugfixing on pictures: 8137 east clearly better; 7918 south looks the same because rock fills its view, not a fault of this ticket. Review 175 under way.

## Independent review 2026-12-30 · 4753cc830cf6 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 4753cc830cf6
- verdict: hold
- check: outdoor_ways_rule_smoke
- source: storage/topics/bugfixing-1224b/review-independent-175.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

30 Dec, review 175: HOLD. The 57 rooms also take the full outdoor exposure, tint and mist, so a lightning flash is 4 to 8 times stronger there. Back in work: sky only; what the dim area seen from 7917 and 7918 is must be named.

## Independent review 2026-12-30 · 135f814cf5b6 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 135f814cf5b6
- verdict: land
- check: outdoor_ways_rule_smoke
- source: storage/topics/bugfixing-1224b/review-independent-178.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

30 Dec: LAND (review 178), taken over as one commit on fix/bugfixing-nobake-1230c. 7918 is not an example of this fault: the dark area there is the closed rock face of room 7916. 8137 east shows real sky and land now.

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
