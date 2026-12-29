---
id: "FIX.2185"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Supported gallery faces, visible painted entrance arch and clear stair, checked in both directions"}
topic_plan: "self"
fast_check: "focused geometry regression"
deep_check: "verify both approaches, stair and gallery from above"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
landed: "6cdf1e836c1d 2026-12-29"
review: {"reviewer": "review_bays and review_bays_fresh", "model": "Codex", "day": "2026-12-28", "sha": "6cdf1e836c", "verdict": "land", "check": ["elven_lids_map_smoke"], "remaining": "Check two stair bays against the gallery approach after landing.", "source": "storage/topics/rivendell-final-1228/bays-review.md and bays-fresh.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "landed": "6cdf1e836c1d 2026-12-29"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2185 — Rivendell entrance 8037 shows exposed stacked slab edges on the eastern view from 8036
## Goal and scope

Request: “Finish Rivendell properly, have workers fix the remaining issues and show me the walk down the valley into the courtyard once NB5 lands.”
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- From 8036 east and 8037 the painted arch stands clear and gallery edges have support, with no slab floating over the stair.
- Keep all exits and the upper route from 8037 to 8050. Verify from the landing as well as below.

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

## Note 2026-12-28

Capture rooms: 8036, 8037, 8050. Evidence storage/topics/rivendell-final-1228/walk/06-house.png

## Independent review 2026-12-28 · 6cdf1e836c · review_bays and review_bays_fresh

- reviewer: review_bays and review_bays_fresh
- model: Codex
- day: 2026-12-28
- sha: 6cdf1e836c
- verdict: land
- check: elven_lids_map_smoke
- remaining: Check two stair bays against the gallery approach after landing.
- source: storage/topics/rivendell-final-1228/bays-review.md and bays-fresh.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
