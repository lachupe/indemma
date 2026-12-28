---
id: "FIX.2053"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "whole-map prop list before and after, gains and losses named"}
topic_plan: "self"
fast_check: "rule test of the matching or counting"
deep_check: "landing gate"
landed: "766fea804ec2 2026-12-28"
landed_work: "70cbfd784cc6"
implementers: ["9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing laptop"]
review: {"reviewer": "fresh Opus subagent", "model": "claude-opus-5-6", "day": "2026-12-28", "sha": "6bd69ee95379", "verdict": "land", "check": ["test_counted_once.py"], "source": "bugfix-1226/2052-2053-review.md", "landed": "766fea804ec2 2026-12-28", "topic": {}, "recorded_by": "9a7686a1-03f3-4834-8fb2-e72fd2753a33"}
closed: "2026-12-28"
---

# FIX.2053 — Counts add up two mentions of one thing, and count things the words say are gone
## Goal and scope

Request: found while fixing FIX.1919, 2026-12-27; filed by Bugfixing laptop.
Outcome: two mentions of one thing count once, and things the words say are gone are neither counted nor drawn.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 37518 draws no standing statues for 'niches with pulled-down statues'.
- 34339, 116656 and 795 count their one thing once.
- The 17 merged numbers that name two real things keep their sum.
- Every room whose count changes is listed over the whole map, gains and losses named separately.
- A rule test is red before and green after.
- Rooms whose readings are unchanged and correct keep their props.

## Validation

tests/test_counted_once.py

## Decisions and evidence

Losses: 37518 statue 24 -> 0, 795 2 -> 1, 34339 3 -> 2, 116656 bench 2 -> 1. No gains. Every other merged number unchanged.

## Handoff / resume

Updated: 2026-12-27 UTC
Commit: d635c4b1afd270b9900df91bede7a391038a00bf
Implemented: a part (a head) and a bare repeat of the room line add no number; a total removal denies (bake/props/amounts.py merge_count, words.py).
Validation: tests/test_counted_once.py red on the old code, green in gate at d635c4b1af (rented; only red: architecture_smoke placement_y prop_anchor.gd:76, inherited). Frame time and the drawn rooms not checked (needs the `props` bake step).
Next action: lead lands it with the no-bake/props package.
Blockers / unverified: none beyond the above.

## Finding

2026-12-27, from FIX.1919. 37518 counts 24 statues from 'niches with pulled-down statues': once FIX.1919 lands 12 would stand where the words say they are gone. bake/props/amounts.py merge_count adds two mentions of one thing: 34339 statue 3, 116656 bench 2, 795 statue 2. Of 20 merged numbers 17 name two real things, so the rule must tell the cases apart by the words. Related: FIX.1902 (denied torches).

## Checked after bake nb4 (2026-12-28)

Picture in bugfix-1226/after-nb4-pics: 37518 has no standing statues. Open: an independent review.

## Independent review 2026-12-28 · 6bd69ee95379 · fresh Opus subagent

- reviewer: fresh Opus subagent
- model: claude-opus-5-6
- day: 2026-12-28
- sha: 6bd69ee95379
- verdict: land
- check: test_counted_once.py
- remaining: nothing
- source: bugfix-1226/2052-2053-review.md
- recorded_by: 9a7686a1-03f3-4834-8fb2-e72fd2753a33

## Side finds of the review (2026-12-28), no part of this ticket's acceptance

95998: a forge and its bellows count as two smithies. 3153, 3151, 101764, 113778: one bed, campfire or hearth probably counted twice; the words can be read either way.

## Independent review 2026-12-28 · 6bd69ee95379 · fresh Opus subagent

- reviewer: fresh Opus subagent
- model: claude-opus-5-6
- day: 2026-12-28
- sha: 6bd69ee95379
- verdict: land
- check: test_counted_once.py
- source: bugfix-1226/2052-2053-review.md
- recorded_by: 9a7686a1-03f3-4834-8fb2-e72fd2753a33
