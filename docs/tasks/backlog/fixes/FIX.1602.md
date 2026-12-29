---
id: "FIX.1602"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "in the game with the baked world, rooms 111352, 112278, 112361 and 112375 have the look of the Mirkwood rooms beside them"}
topic_plan: "self"
fast_check: "python3 tests/test_rooms_without_region.py"
deep_check: "bake with the entries, then before and after pictures"
implementers: ["8a4720e5-4b8c-5511-b19f-daf42d23a017", "Graphics"]
review: {"reviewer": "fresh indemma-reviewer subagent, wrote no code", "day": "2026-12-23", "sha": "5ff154025122", "verdict": "land", "check": ["test_rooms_without_region.py"], "remaining": "The bake with a found refresh; pictures of 112361 and 120168 after it", "source": "storage/topics/bree-finish/1223/rooms-without-region-review.md", "topic": {}, "recorded_by": "8a4720e5-4b8c-5511-b19f-daf42d23a017"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1602 — Rooms of the map without an area have no region and are drawn in ordinary country colours
## Goal and scope

Request: the finding below (review of FIX.1554). The Graphics session chose option A on 2026-12-23; whether it goes into the bake is asked of the user separately.
Outcome: the open-world rooms without an area whose exits reach one region, and whose words fit it, carry a `region` entry in `data/overlays/regions.json`. No rule in code, no `area` invented. Rooms inside instances and unclear rooms stay as they are.
Depends on: a bake.
Constraints: an entry in `layout_hand.json` still wins; a room's words win over its neighbours.

## Acceptance

- After the bake, rooms 111352, 112278, 112361 and 112375 have the look of the Mirkwood rooms beside them.
- Every region entry of this ticket is on a room without an area and names the one region its exits reach.
- An entry in `layout_hand.json` still wins over it.
- Rooms whose words say otherwise (107233, 109082, 111765, 111955, 112377 and others in the findings) have no region.

## Validation

- `python3 tests/test_rooms_without_region.py`
- After the bake: before and after pictures of the places named in `storage/topics/bree-finish/1223/rooms-without-region.md`.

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

## Finding 2026-12-23

Found in the review of the plant colours (FIX.1554). 1156 of 30057 rooms have no area line in the map, so MapOverlay.region_of() returns nothing and their trees, plants and ground take ordinary country colours. 70 of them lie beside a Mirkwood or Dol Guldur room; seen in the pictures from 116267, where the trees of rooms 111352, 112278, 112361 and 112375 stay yellow-green among dark Mirkwood trees. Wanted: each such room gets the region it stands in, by its own region entry in data/overlays or by a rule from its neighbours; rooms that belong to ordinary country keep it. Not looked at: whether the missing region also changes music, land or other region rules in these rooms, and whether a bake is needed. Details: storage/topics/bree-finish/1223/plant-review-3.md.

## Built 2026-12-23

5ff1540251 on fix/rooms-without-region-1602-1223: 78 region entries and tests/test_rooms_without_region.py; 21 of the 99 rooms left out because their words say otherwise. Not baked, not gated, not handed over: the bake is asked of the user. Details, picture places and the tree check: storage/topics/bree-finish/1223/rooms-without-region.md.

## State 2026-12-24

Built, reviewed LAND, gate passed: fix/rooms-without-region-1602-1223 @ 5ff1540251. Waits for the user's yes (it changes what is seen in 78 rooms: canopy, gloom, trees, rock); missed the bake of the night for that. Before its bake: the found refresh. After it: pictures of 111352, 112361 (doubtful canopy), 120168, 3290.

## The user's decision 2026-12-24

The user, 2026-12-24 about 01:20, on 'May the 78 rooms get their region?' (told: canopy, gloom, cobwebs, dead trees in 22 Mirkwood rooms; colours, trees and rock elsewhere): 'yes'.

## Independent review 2026-12-23 · 5ff154025122 · fresh indemma-reviewer subagent, wrote no code

- reviewer: fresh indemma-reviewer subagent, wrote no code
- day: 2026-12-23
- sha: 5ff154025122
- verdict: land
- check: test_rooms_without_region.py
- remaining: The bake with a found refresh; pictures of 112361 and 120168 after it
- source: storage/topics/bree-finish/1223/rooms-without-region-review.md
- recorded_by: 8a4720e5-4b8c-5511-b19f-daf42d23a017

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
