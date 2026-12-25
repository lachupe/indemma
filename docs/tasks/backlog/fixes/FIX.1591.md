---
id: "FIX.1591"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The roads of 117097 and 117063 run unbroken and at full width to the entrance of Bree's miniature and are the most worn track there"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_town_roads"
deep_check: "bake 7p and 7c, then pictures of 117097 and 117063"
implementers: ["8a4720e5-4b8c-5511-b19f-daf42d23a017", "Road into Bree", "worker of the Graphics session"]
landed: "87b343a3b7e3 2026-12-24"
landed_work: "87b343a3b7e3"
review: {"reviewer": "fresh reviewer of the Graphics session", "day": "2026-12-23", "sha": "87b343a3b7e3", "verdict": "land", "check": ["test_town_roads.py", "test_paint_stage.py"], "remaining": "The bake (5, 7, 7p, 7c, 7s): code and new world data land together; pictures of 117097 and 117063 after it", "source": "storage/topics/bree-finish/1223/road-into-bree-review-2.md", "topic": {}, "recorded_by": "8a4720e5-4b8c-5511-b19f-daf42d23a017", "landed": "87b343a3b7e3 2026-12-24"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1591 — The Old East Road stops in the grass before Bree's miniature (117097 east): a road that leads into a town runs up to its gate, as the most used track
## Goal and scope

Request: the user, 2026-12-23, on the picture of 117097: "The road in front of bree should not cut like that, it goes INTO the city. There will be the most used track of it"
Outcome: a road the map marks, that is not hidden and leads into a site drawn as a miniature with a proven entrance, runs unbroken and at full width to that entrance; into a town it is the most worn track there. Unmarked, hidden and unproven ways stay as they are.
Depends on: none (FEAT.691 owns the miniature, its hedge and gate)
Constraints: the land's roads come from the bake's paint (7p) and their wear from the cover (7c); nothing at runtime; no new shader variant or sampler.

Fact and owner: new: way.into_town, bake/paint/site_roads.py:roads_into

## Acceptance

- The road of 117097 runs unbroken and at full width to the opening of the west gate of Bree's hedge; the road of 117063 likewise to the ditch's outer lip on the east side.
- The road into the town is more worn than the earth roads round it, muted, no painted stripe.
- A changed row of the site moves the road's end with it.
- No road is drawn to a hidden way, with Discovery on or off.

## Validation

- tests/test_town_roads.py (red on the old paint, green on the new).
- After a bake of 7p and 7c: pictures of 117097 (`#view play-117097-h13:117097:orbit:0:0.7:46`) and 117063.

## Decisions and evidence

- The cause: painted_walks() dropped every walk that ends on a `level: "way"` pad; Bree's is one, so the two rooms were dead ends and their road ran out to a point.

## Handoff / resume

Updated: 2026-12-23
Branch fix/road-into-bree-1223; needs a bake before it shows.

## Note 2026-12-23

The branch removes small_town.gd's bare earth strip before the hedge, so the painted road is seen: it must land TOGETHER with the world data of the bake that carries it (steps 5, 7, 7p, 7c, 7s). With the code alone no road is drawn between the room and the hedge. The cover changes three cells: (212,-78), (213,-78), (214,-78).

## Independent review 2026-12-23 · 87b343a3b7e3 · fresh reviewer of the Graphics session

- reviewer: fresh reviewer of the Graphics session
- day: 2026-12-23
- sha: 87b343a3b7e3
- verdict: land
- check: test_town_roads.py, test_paint_stage.py
- remaining: The bake (5, 7, 7p, 7c, 7s): code and new world data land together; pictures of 117097 and 117063 after it
- source: storage/topics/bree-finish/1223/road-into-bree-review-2.md
- recorded_by: 8a4720e5-4b8c-5511-b19f-daf42d23a017

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
