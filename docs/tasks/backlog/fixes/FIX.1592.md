---
id: "FIX.1592"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "House kit track"
verification: {"visual": "From 11603 looking north the road runs into Tharbad"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "tests/test_town_roads.py"
deep_check: "Look from 11603 after the bake"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit", "House kit worker"]
landed: "4837e3de09c9 2026-12-25"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1592 — Tharbad: the road north of 11603 stops short of the town, because the map does not flag that way as a road
## Goal and scope

Request: Found by FIX.1591 (Bree's roads run into the town), 2026-12-23: 11603 north into Tharbad has no ROAD flag on the map; only a hand's 'trodden' marks it, and the road paint does not read that.
Outcome: The road north of 11603 runs into Tharbad like the roads FIX.1591 cured, although the map does not flag that way as a road. How (rule or hand flag): not decided.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Seen from 11603 looking north, the road continues to the town and does not stop short of it.

## Validation

tests/test_town_roads.py (named by the review of 2026-12-24); a look from 11603 after the bake. Details: storage/topics/bree-finish/1223/road-into-bree.md and road-into-bree-review.md.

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

## Found, 2026-12-23

Found by FIX.1591 (Bree's roads run into the town). 11603 north into Tharbad has no ROAD flag on the map; only a hand's 'trodden' marks it, and the road paint does not read that, so the rule of FIX.1591 does not reach it. Details: storage/topics/bree-finish/1223/road-into-bree.md and road-into-bree-review.md.

## Independent review 2026-12-24 · 63065fc2d7d2 · fresh reviewer, 24 Dec

- reviewer: fresh reviewer, 24 Dec
- day: 2026-12-24
- sha: 63065fc2d7d2
- verdict: land
- check: test_town_roads.py
- source: storage/topics/feat-633/review-43/claude-1221/review-house-tickets-1224.md
- recorded_by: 1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a

## Capture rooms (House kit, 2026-12-24)

Capture rooms: 11603

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
