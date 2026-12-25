---
id: "FIX.1569"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "every reader answers the hand value for a room that has one"}
topic_plan: "self"
fast_check: "the layer rule test"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "worker FIX.1569"]
landed: "694ad32b46e2 2026-12-25"
landed_work: "47237ae19ac8"
review: {"reviewer": "fresh reviewer hand values", "day": "2026-12-24", "sha": "694ad32b46e2", "verdict": "land", "check": ["test_room_materials.py", "test_keyed_table.py", "test_road_surfaces.py"], "source": "<storage>/topics/bugfixing-1223/review-1569.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "landed": "694ad32b46e2 2026-12-25"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1569 — A hand value for a room's floor or state is lost: bake readers take it from different overlay layers
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: Every bake reader of a room's floor or state takes it through one resolver in the overlay layer order, so a hand value always counts.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Room 5765 (MAPEDIT.1188), marked abandoned by hand, gets the cover of an abandoned room.
- A rule test per reader and layer: a value in the highest layer wins.
- The layer files each reader uses are in its cache key.
- The rooms that change over the whole map are listed with the hand value that now counts.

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

## Finding 2026-12-23 (Mapedits)

Request: MAPEDIT.1188, room 5765: "this one is desolated. a bit of wheat, but mostlz grass". The hand state 'abandoned' is applied, but cover.json for 5765 still says weeds patches, variant 0, basis neighbour. Read by a worker, not proven by a run: road_surfaces.load_materials() and the desolation reader read readings_materials.json only, and room_floors misses layout_hand.json. Wanted: one resolver in the overlay layer order for all readers, its files in the cache keys, a rule test per reader and layer. MAPEDIT.1188 names FIX.1348, which does not exist; this ticket takes its place.

## Independent review 2026-12-24 · 694ad32b46e2 · fresh reviewer hand values

- reviewer: fresh reviewer hand values
- day: 2026-12-24
- sha: 694ad32b46e2
- verdict: land
- check: test_room_materials.py, test_keyed_table.py, test_road_surfaces.py
- source: <storage>/topics/bugfixing-1223/review-1569.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Note 2026-12-24

For the joint Bugfixing bake branch after nb1233: fix/1569-hand-values-count-b-1224 @ 694ad32b46e2766c57748b53f0f1f4b306a8f6f8, review LAND. House kit agreed to the 93 streets (board 1e7ec433a567). In the joint branch: add 121484's state to its spec hand_20261107_greenway.json, regenerate the facts table after fix/house-tickets-1224. Rooms changed: 46 and the 93 streets. Capture rooms: 5765 north and east, 1681 north, 25 west, 121484 south, 8062 west.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
