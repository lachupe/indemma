---
id: "FIX.1749"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "way_models_walk_smoke no longer lists 8020 or 105226 as known"}
topic_plan: "self"
fast_check: "way_models_walk_smoke, building_fronts_smoke"
deep_check: "pictures of 8020 and 105226 after bake"
landed: "4c67d7dd58e9 2026-12-26"
landed_work: "c3415e17a2b6"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "71e682b28a9b", "verdict": "land", "check": ["test_hillside.py"], "remaining": "bake, then the doors of 8020 and 105226 north in pictures", "source": "storage/topics/bugfixing-1224b/review-independent-1748c.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "4c67d7dd58e9 2026-12-26"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "fixer-1748"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1749 — The fronts at 8020 and 105226 (Rivendell) stand 14 units beside their way
## Goal and scope

Request: found by the independent review of FIX.1740 (Bugfixing session, 2026-12-25).
Outcome: the building in Rivendell that is the way 8020 and 105226 stands at that way.

## Acceptance

- The front of 8020 and of 105226 stands at its side, with the walk's end at its door.
- way_models_walk_smoke no longer prints them as known.

## Validation

way_models_walk_smoke (its printed list of fronts beside the walk), building_fronts_smoke; pictures of the rooms after the bake.

## Decisions and evidence

Their mouth_seats rows are not laid ("the room has no plate on the land"), the hand's place along the side is 16 and -16, outside the 8-unit half side, and their frame is space:rivendell-2, which BuildingFront.stand() refuses. The layout footprint then puts the model 14 units aside. Not the units fault of FIX.1738.
Picture: storage/rented/results/fix-1740-walk-through-opening-1225-1225-215206-692234/pics/FAR.png (small pavilion, lower right).
Source: storage/topics/bugfixing-1224b/review-independent-1740b.md and 1740-findings.md.

## Independent review 2026-12-25 · ab800d69a1 · reviewer-1748-747445ee

- reviewer: reviewer-1748-747445ee
- model: Gemini
- day: 2026-12-25
- sha: ab800d69a1
- verdict: land
- check: test_hillside.py, way_models_walk_smoke
- source: storage/topics/bugfixing-1225-b1/review-FIX.1748-1749.md
- recorded_by: unregistered

## Independent review 2026-12-26 · ab800d69a115 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: ab800d69a115
- verdict: land
- check: test_hillside.py
- remaining: its bake; then way_models_walk_smoke green and a picture of both doors
- source: storage/topics/bugfixing-1224b/review-independent-1748.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · 7c5e93026bf9 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 7c5e93026bf9
- verdict: land
- check: way_models_walk_smoke
- remaining: found_refresh and its bake, then way_models_walk_smoke green for 105226 and 8020, and a picture.
- source: storage/topics/bugfixing-1224b/review-independent-1748.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · 71e682b28a9b · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 71e682b28a9b
- verdict: land
- check: test_hillside.py
- remaining: bake, then the doors of 8020 and 105226 north in pictures
- source: storage/topics/bugfixing-1224b/review-independent-1748c.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
