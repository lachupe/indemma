---
id: "FIX.1568"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "the ridge north of 5370 has no flat steps"}
topic_plan: "self"
fast_check: "a made-up ridge of two rooms"
deep_check: "bake"
landed: "6b47c3adae26 2026-12-25"
landed_work: "d2efcd3de754"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "111fddf496", "verdict": "land", "check": ["test_coarse_bodies.py"], "remaining": "picture of the ridge north of 5370, count after the bake", "source": "storage/topics/bugfixing-1224b/review-independent-66.md", "landed": "6b47c3adae26 2026-12-25", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1568 — A border ridge's crest stands as one flat level per map column
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Neighbouring strips of one border ridge share their crest heights: no flat plate wider than half a cell beside a riser over 1.0, counted over the whole map before and after.
- The ridge north of 5370 Abandoned Farm no longer looks moulded in steps (the user's look on a picture).
- No other land changes.

## Validation

- A made-up ridge over two rooms of unlike crest, red without the fix; the whole-map count.

Capture rooms: 5370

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

## Finding 2026-12-23 (Mapedits)

Request: MAPEDIT.502, 2026-11-07, 5370 Abandoned Farm: the hills to the north look "molded". Split from FIX.1374 (part B). Cause, read and proven on released data: each room's strip of a border ridge has its own crest (floor + max(rise_at(), EDGE_HILL_RISE)), rasterised in bake/surface/surface_window.py, so the top is one flat level per map column with a narrow riser between. Wanted: neighbouring strips share their crest heights along the ridge. Acceptance: no flat plate wider than half a cell beside a riser over 1.0. Order agreed with Bake: before/after picture on a trial surface, the user's look, then a bake. Does not hold FIX.1374 back.

## Judged 2026-12-25 by the session that ran the worker

Bugfixing read the whole diff of 6b47c3adae and would land it: both strips give the same crest at every point between their middles, right and left agree with the map's north, avoid and caps still clip after the crest. Check: tests/test_coarse_bodies.py. Not entered as the independent review: the record tool refuses this session, which holds the pickup (a Sonnet worker wrote the code). Needs a bake. Still open: an independent review; after the bake the ridge north of 5370, and the bake diff showing no other land and no floor or way of a room changed.

## Independent review 2026-12-25 · 6b47c3adae · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 6b47c3adae
- verdict: land
- check: test_coarse_bodies.py
- source: storage/topics/bugfixing-1224b/review-independent-1568.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-27 · 111fddf496 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 111fddf496
- verdict: land
- check: test_coarse_bodies.py
- remaining: picture of the ridge north of 5370, count after the bake
- source: storage/topics/bugfixing-1224b/review-independent-66.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
