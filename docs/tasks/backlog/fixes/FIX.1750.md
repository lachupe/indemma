---
id: "FIX.1750"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Found hidden plank door draws boards straps and latch while unfound stays plain"}
topic_plan: "self"
fast_check: "way_looks smoke"
deep_check: "picture of 10991 found and not found"
requests: []
dropped_requests: ["FIX.979"]
landed: "06c2f7d5000b 2026-12-26"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "fixer-1750"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "06c2f7d500", "verdict": "land", "check": ["way_object_smoke"], "remaining": "picture of 10991 found and unfound", "source": "storage/topics/bugfixing-1224b/review-independent-66.md", "landed": "06c2f7d5000b 2026-12-26", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1750 — A found hidden door of planks is a flat brown board without boards, straps or latch
## Goal and scope

Request: found while working on FIX.979 (Bugfixing session, 2026-12-25).
Outcome: a hidden door that has been found looks like any other timber door of its place; while not found nothing tells of it.

## Acceptance

- A found hidden way with a plank leaf shows the boards, straps and latch an ordinary plank door has.
- Before it is found nothing in the picture, the name on screen or the walk differs from today.

## Validation

way_looks smoke; picture of 10991 found and not found.

## Decisions and evidence

WayObject.leaf_node() passes secret_way() to WayLooks.build() (src/runtime/rooms/way_looks/way_looks.gd), which hangs any way with a secret face without plank_detail(), found or not. 118 secret ways, 120 leaves (62 on house models, 58 way-object doorways) on the baked ways of 2026-12-25; so since cde1bc38d4, on purpose. Smallest cure: draw the detail when the way is not secret or is found.
Source: storage/topics/bugfixing-1224b/979-findings.md.

## Independent review 2026-12-25 · 06c2f7d500 · reviewer-1750-9b19bd9b

- reviewer: reviewer-1750-9b19bd9b
- model: Gemini
- day: 2026-12-25
- sha: 06c2f7d500
- verdict: land
- check: way_object_smoke
- source: storage/topics/bugfixing-1225-b1/review-FIX.1750.md
- recorded_by: unregistered

## Request link 2026-12-25

quoted as origin only, no player camera request (requests none. dropped FIX.979, which held requests of its own that are not settled there)

## Independent review 2026-12-26 · 06c2f7d5000b · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 06c2f7d5000b
- verdict: land
- check: way_object_smoke
- remaining: The picture of 10991, found and not found.
- source: storage/topics/bugfixing-1224b/review-independent-1750.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Seen in the new world

2026-12-26, world of nb1226, 10991 east. Found: a plank door with straps and latch (storage/rented/results/tmp-bf-nobake-on-main-1226-1226-163609-247617/pics/g10991found.png). Not found: a closed timber wall like the others, no door, no name (storage/rented/results/tmp-bf-nobake-on-main-1226-1226-165913-934763/pics/x10991.png). Both acceptance lines hold.

## Independent review 2026-12-27 · 06c2f7d500 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 06c2f7d500
- verdict: land
- check: way_object_smoke
- remaining: picture of 10991 found and unfound
- source: storage/topics/bugfixing-1224b/review-independent-66.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
