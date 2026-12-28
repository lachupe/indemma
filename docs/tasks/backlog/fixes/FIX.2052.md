---
id: "FIX.2052"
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
review: {"reviewer": "fresh Opus subagent", "model": "claude-opus-5-6", "day": "2026-12-28", "sha": "6bd69ee95379", "verdict": "land", "check": ["test_reread_match.py"], "source": "bugfix-1226/2052-2053-review.md", "landed": "766fea804ec2 2026-12-28", "topic": {}, "recorded_by": "9a7686a1-03f3-4834-8fb2-e72fd2753a33"}
closed: "2026-12-28"
---

# FIX.2052 — Seven rooms draw furniture with the numbers of other items: reread answers are matched by list position
## Goal and scope

Request: found while fixing FIX.1919, 2026-12-27; filed by Bugfixing laptop.
Outcome: an answer from a rereading is applied only to the item it was asked about, for every rereading source.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- An answer is matched by what it was about (the item's quote), or refused when the reading has changed; never by list position alone.
- 11601: the desks, the shelf, the crates and the table each have their own number.
- Every room whose props change is counted over the whole map, gains and losses named separately.
- A rule test is red before and green after.
- Rooms whose readings are unchanged and correct keep their props.

## Validation

tests/test_reread_match.py

## Decisions and evidence

An answer matched by its words; a confirmed answer no item takes stands as its own thing while the room's words hold its quote, never adding to a standing thing's number. Whole map with the bake's last pass, both tickets: base 33844 pieces, head 33900; against 881bbcbff5 85 pieces back in 82 rooms (33 restored from base, 52 new), and 14427 drops the tent it saw through the way. Lists and named open items: storage/bugfix-1226/2052-findings.md. 20758 (one plant as herbs and flowers) and 5213 (tree and bush) remain. Fresh review: LAND at a8526a66e2; after it only one test sentence changed.

## Handoff / resume

Updated: 2026-12-27 UTC
Commit: d635c4b1afd270b9900df91bede7a391038a00bf
Implemented: each reread answer carries what it was asked about; bake/props/reread_match.py gives it to the item its words fit best, else refuses it and the reading decides.
Validation: tests/test_reread_match.py red on the old code, green in gate at d635c4b1af (rented; only red: architecture_smoke placement_y prop_anchor.gd:76, inherited). Frame time and the drawn rooms not checked (needs the `props` bake step).
Next action: lead lands it with the no-bake/props package.
Blockers / unverified: none beyond the above.

## Finding

2026-12-27, from FIX.1919. bake/props/decide.py:745 matches a reread answer (readings_rr7, p0, p1 ...) to a reading's props by list position, without checking what the answer was about. 11601: the desks' number goes to the shelf, the crates' to the table. At least mume:13315265, 2719631, 7975270, 11668488, 2401953, 3617596, mm:105919; 26 rooms have answers past the end of their list. Root cure: key the answer on the item's quote, or refuse an answer whose reading changed. Details storage/bugfix-1226/1919-findings.md.

## Checked after bake nb4 (2026-12-28)

Picture in bugfix-1226/after-nb4-pics: 11601 has desks, a shelf and crates of their own; 14417 has no stone blocks. Open: an independent review.

## Independent review 2026-12-28 · 6bd69ee95379 · fresh Opus subagent

- reviewer: fresh Opus subagent
- model: claude-opus-5-6
- day: 2026-12-28
- sha: 6bd69ee95379
- verdict: land
- check: test_reread_match.py
- remaining: nothing
- source: bugfix-1226/2052-2053-review.md
- recorded_by: 9a7686a1-03f3-4834-8fb2-e72fd2753a33

## Side finds of the review (2026-12-28), no part of this ticket's acceptance

108163: the boulders under the fungus are not drawn (also before). 20758, 98319, 107999, 5213: one mention drawn as two kinds.

## Independent review 2026-12-28 · 6bd69ee95379 · fresh Opus subagent

- reviewer: fresh Opus subagent
- model: claude-opus-5-6
- day: 2026-12-28
- sha: 6bd69ee95379
- verdict: land
- check: test_reread_match.py
- source: bugfix-1226/2052-2053-review.md
- recorded_by: 9a7686a1-03f3-4834-8fb2-e72fd2753a33
