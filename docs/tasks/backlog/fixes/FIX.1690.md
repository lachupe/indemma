---
id: "FIX.1690"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A bare rack in a door's name is not read as a shelf"}
topic_plan: "self"
fast_check: "the reading's unit test"
deep_check: "landing gate and the look or count named in the verification"
landed: "ab7770304a28 2026-12-25"
landed_work: "4df96ab8612d"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "6bd69ee95379", "verdict": "land", "check": ["test_edges_door_look.py"], "source": "storage/topics/bugfixing-1224b/review-independent-102.md", "landed": "ab7770304a28 2026-12-25", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1690 — Old Orc Caves torture chamber 15290: the cover of the hidden door named rack is a bright bookcase; it should be a torture rack or rock and not draw the eye
## Goal and scope

Request: found in the orc caves study (FEAT.776), pictures of 2026-12-25 on main 525c8f09f3; not a user request.
Seen: in room 15290 the north side's hidden door "rack" is covered by a bright bookcase, the clearest thing in a dark room.
Outcome: the cover fits a torture chamber and does not draw the eye: a torture rack ("different devices of the precise purpose of which you are unsure") or plain rock. The hidden door stays hidden and is never named or lit up.
Depends on: nothing. Related: FEAT.776.
Constraints: hidden doors stay hidden; orc caves are cave rock with orc parts as dressing (ADR 0095).

## Acceptance

- From inside 15290 looking north no bookcase shows; the cover is a torture device or rock, no brighter than the wall beside it.
- A found door still opens as before.
- Check whether other hidden doors named "rack" get the same bookcase, and settle them by their room's words.

## Validation

Not chosen yet. A look at 15290 north, before and after, is required.

## Decisions and evidence

- Picture before: arch `storage/topics/orc-caves/today/ooc-torture.png`.
- Guess, not checked: the cover is chosen from the door's name, where "rack" was read as a shelf.

## Handoff / resume

Updated: 2026-12-25

## Note 2026-12-25

In work since 2026-12-25 04:15: branch fix/1690-rack-cover-1225, a worker of the Bugfixing session.

## Note 2026-12-25

Built 2026-12-25: fix/1690-rack-cover-1225b (gate PASSED on the same content as d1f0902fc9); needs a bake and an independent review; goes into Bugfixing's next joint branch.

## Independent review 2026-12-25 · ab7770304a · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: ab7770304a
- verdict: land
- check: test_edges_door_look.py
- source: storage/topics/bugfixing-1224b/review-independent-1690.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-27 · ab7770304a · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: ab7770304a
- verdict: land
- check: test_edges_door_look.py
- remaining: picture of 15290 north
- source: storage/topics/bugfixing-1224b/review-independent-66.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

- 2026-12-28, pictures of main 6bd69ee953 (baked), looked at by the Bugfixing main session: holds. 15290 north, unfound: plain rock, no bookcase; found: the opening (storage/rented/results/probe-look-nb4-1228-1228-083508-3888879/pics/15290n_u.png, 15290n_f.png).

## Independent review 2026-12-28 · 6bd69ee95379 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 6bd69ee95379
- verdict: land
- check: test_edges_door_look.py
- source: storage/topics/bugfixing-1224b/review-independent-102.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
