---
id: "FIX.2071"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "loose things of cave rooms stand out of the rock"}
topic_plan: "self"
fast_check: "prop_amounts_smoke"
deep_check: "landing gate"
landed: "ac0fd947d9b6 2027-01-01"
landed_work: "e86bed2c3f62"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "closing reviewer", "model": "opus", "day": "2027-01-01", "sha": "b23d4ebf76", "verdict": "land", "check": ["prop_amounts_smoke"], "source": "<storage>/topics/bugfixing-1230/REVIEW-closing-0101.md", "landed": "ac0fd947d9b6 2027-01-01", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
closed: "2027-01-01"
---

# FIX.2071 — Loose cave furniture (pots, crates, stones, stumps) stands inside the solid rock, unseen
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A seeded thing is not tucked against a side that is solid rock: the count of loose things more than 0.5 inside the rock over all cave shell rooms, before and after.
- No thing a room's words name is lost.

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

## Note 2026-12-27

Measured 27 Dec on main 049c22b380 (every cave shell room's drawn props): about 200 loose pieces in some 200 rooms stand more than 0.5 inside the rock, some over 3 deep, so nobody sees them: pot 53, stones 53, crate 25, log 31, stump 17, plant 12, fence 6 and a few others (90 murals show the same holder place, but their picture may be laid on the rock separately: not checked). Likely cause, not proven: seeded pieces (room accents, origin seeded) carry their own at and never pass PropSlots.usable(), the only place that asks CaveRoomField.in_rock(). Examples: 9422 pot, 38023 crate, 111858 stump, 118681 stones. Low priority: unseen, but built and drawn. Data: storage/rented/results/probe-wall-pieces-1927-1227-1227-132131-137038/old.log, compared with storage/topics/goblin-shape/round-1227-mouths/cmp.py.

## Note 2026-12-27

2026-12-27: likely the same: black sickles on the floor of 109840 and 8610 are separate objects mostly sunk in the floor, not holes; not identified. In 8610 loose stones are planned 0.10 to 0.15 under the drawn floor while only 0.12 to 0.22 high. See storage/topics/goblin-shape/STREAKS-1227.md (laptop).

## Done 2026-12-31 (D2)

fix/loose-things-1231 @ c2d438d0c5. Seeded things deeper than 0.5 in rock over all cave shell rooms: 212 before, 0 after. No item the words name lost. 39 seeded accents no longer placed (34 had been unseen in rock). prop_amounts_smoke passed; props_smoke fails one tree check, the same on main code. Not done: pictures, independent review.

## Independent review 2026-12-31 · c2d438d0c5 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: c2d438d0c5
- verdict: land
- check: prop_amounts_smoke
- source: <storage>/topics/bugfixing-1230/review-344.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2027-01-01 · b23d4ebf76 · closing reviewer

- reviewer: closing reviewer
- model: opus
- day: 2027-01-01
- sha: b23d4ebf76
- verdict: land
- check: prop_amounts_smoke
- source: <storage>/topics/bugfixing-1230/REVIEW-closing-0101.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a
