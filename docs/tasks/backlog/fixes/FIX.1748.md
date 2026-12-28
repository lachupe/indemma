---
id: "FIX.1748"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "way_models_walk_smoke fails on misaligned footprint fronts and passes with 0 bad fronts"}
topic_plan: "self"
fast_check: "way_models_walk_smoke, building_fronts_smoke"
deep_check: "pictures after bake"
landed: "66b84e8d41b6 2026-12-26"
landed_work: "c3415e17a2b6"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "46d841ce1231", "verdict": "land", "check": ["way_models_walk_smoke", "test_edges_sides.py"], "remaining": "bake; then 105226, 8344 and 8020 must be green; look at 87 east", "source": "storage/topics/bugfixing-1224b/review-independent-1748d.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "66b84e8d41b6 2026-12-26"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "fixer-1748"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1748 — A house front placed by the room's footprint stands beside or over the end of its walk
## Goal and scope

Request: found by the independent review of FIX.1740 (Bugfixing session, 2026-12-25).
Outcome: a front stands where its way ends also where the bake has no laid row for it, so the figure does not walk into the model or past it. Settle where the model stands first; the walk follows it.

## Acceptance

- The fronts placed by the layout footprint have the walk's end at their face, not beyond it.
- way_models_walk_smoke fails on them instead of printing them.

## Validation

way_models_walk_smoke (its printed list of fronts beside the walk), building_fronts_smoke; pictures of the rooms after the bake.

## Decisions and evidence

Of 31 fronts placed by the footprint 26 have the walk's end beyond the face: 121458 (-4.77), 110537, 120663 south (-3.20), 98914 (0.09), 117418 east, 9575 south (0.00), 120878 west, 7589 north, 12638 south, 110719, 2423 west, 4682, 12112, 11969, 120584.
More than 0.5 aside: 14094 east 8.00, 117802 east 6.35 (a village miniature), 8640 north 2.00, 17760 north 1.60, 8344 west 1.44. Of 88 models at the side 14 are more than 0.5 aside (107803 6.00, 20712 5.20, 8565 3.89).
98914's laid row is refused because its room is drawn at a scale (FIX.614).
The far-ways label uses the side's middle and can sit up to 7 units from a cured front.
Source: storage/topics/bugfixing-1224b/review-independent-1740b.md and 1740-findings.md.

## Independent review 2026-12-25 · ab800d69a1 · reviewer-1748-747445ee

- reviewer: reviewer-1748-747445ee
- model: Gemini
- day: 2026-12-25
- sha: ab800d69a1
- verdict: land
- check: way_models_walk_smoke
- source: storage/topics/bugfixing-1225-b1/review-FIX.1748-1749.md
- recorded_by: unregistered

## Independent review 2026-12-26 · ab800d69a115 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: ab800d69a115
- verdict: hold
- check: way_models_walk_smoke
- remaining: a placed front's opening recorded only with its face in the room or a real door, never a spot outside the room; the smoke fails on the raw place
- source: storage/topics/bugfixing-1224b/review-independent-1748.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · 7c5e93026bf9 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 7c5e93026bf9
- verdict: hold
- check: way_models_walk_smoke
- remaining: 17760 north and 8344 west walk beside their door now.
- source: storage/topics/bugfixing-1224b/review-independent-1748.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · 50fd103c864b · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 50fd103c864b
- verdict: land
- check: way_models_walk_smoke, test_edges_sides.py
- remaining: only in a baking package together with FIX.1749; after the bake look at 87 east and 8344 west
- source: storage/topics/bugfixing-1224b/review-independent-1748b.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

2026-12-26: taken out of the joint landing. Merged with main 608a33c999 the walk smoke also fails at 21821 north and 3268 south, and test_hillside.py at naron-s-mansion (FIX.1749). Back with the worker; the LAND of 50fd103c86 does not hold for the merged tree.

## Independent review 2026-12-26 · 71e682b28a9b · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 71e682b28a9b
- verdict: hold
- check: way_models_walk_smoke
- remaining: the facts row's third case; the smoke's exemption must be earned from the data
- source: storage/topics/bugfixing-1224b/review-independent-1748c.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · 46d841ce1231 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 46d841ce1231
- verdict: land
- check: way_models_walk_smoke, test_edges_sides.py
- remaining: bake; then 105226, 8344 and 8020 must be green; look at 87 east
- source: storage/topics/bugfixing-1224b/review-independent-1748d.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
