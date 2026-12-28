---
id: "FIX.1710"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"visual": "9655, 12702 and 21562: the stair or shaft head stands on something, with no crag under it, and does not float"}
topic_plan: "self"
fast_check: "placement_contract_smoke"
deep_check: "landing gate and the picture or count named in the verification"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "57018b20d81e 2026-12-28"
landed_work: "d67747a9cbe6"
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1710 — Shaft heads and stair heads in the open stand on a rock foot: their room's floor lies above the land (22 places)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 9655, 12702 and 21562: the stair or shaft head stands on something, with no crag under it, and does not float.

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

## Finding 2026-12-25

Found by the census of FIX.1304 (main 56b35d0fab): 15 shaft heads and 7 stair heads carry a rock foot (Placement.FOOT) with 0.4 to 9 m of air under the piece, because the room's floor stands above the land there. Read from code and numbers, not traced room by room, and not seen in pictures. Not part of FIX.1304 (waymarks, thickets, cave knobs). Belongs to the same wish of the user (FIX.538, 2026-11-15): 'Can we get rid of it and sit the object properly instead during bake?' Open: why the floor lies so high in each case (a raised room, a hill beside it, a room drawn small), then whether the land rises to the head or the head comes down. Census: <storage>/topics/bugfixing-1224b/1304-findings.md

## Capture

Capture rooms: 9655, 12702, 21562

## Independent review 2026-12-25 · 65a22635ec20 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 65a22635ec20
- verdict: hold
- check: placement_contract_smoke
- remaining: the player's walk takes the stair's foot on the land; then the bake and pictures
- source: storage/topics/bugfixing-1224b/review-independent-1710.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-25 · 7761ba5028d2 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 7761ba5028d2
- verdict: land
- check: far_ways_smoke, placement_contract_smoke, test_way_heights.py, test_way_records_contract.py
- remaining: the bake; pictures 12702 13065 9655 2334 2123 3275 21570 110502 110521 17720 108052 21562 106509 11313 38102 17771 and the walk by the way up in 12702 and 13065
- source: storage/topics/bugfixing-1224b/review-independent-1710.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

2026-12-26, Bugfixing, pictures on main d8e79d7a0e (storage/rented/results/main-1226-024332-727952/pics): 9655's stair and 12702's trapdoor stand on the land, no crag under them. 21562 is hidden by its trees in this view: not judged.

## Seen in the new world

2026-12-26, world of nb1226, pictures storage/rented/results/tmp-bf-nobake-on-main-1226-1226-164928-549136/pics/h9655.png h12702.png h21562.png. 9655 and 12702: the stair head stands on the land, no crag under it. 21562: hidden by tree crowns from above, not judged.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
