---
id: "MAPEDIT.941"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7f36a6f490f92594eb09b1fed1530bf2"
requested_at: "2026-11-17T20:20:08Z"
implementers: ["5ca783d7-c4f8-40ba-9cc1-e11b40cb304e", "6403b04e-c62a-49a2-ae8c-4093629084d1", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "Map edits: rock overhang 111518, Animal Pen 8343", "Mapedit orphans", "Mapedits"]
landed: "9a6d93f6c432 2026-12-28"
landed_work: "0af6d208f8dc"
review: {"reviewer": "indemma-reviewer-ac171a76", "model": "opus", "day": "2026-12-28", "sha": "30a16fe59c72", "verdict": "land", "check": ["test_front_stair_plates.py", "test_height_grid.py"], "remaining": "Pictures after the next bake", "source": "review-941-pen-land.md", "topic": {}, "recorded_by": "6403b04e-c62a-49a2-ae8c-4093629084d1", "landed": "9a6d93f6c432 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# MAPEDIT.941 — make this rooms floor more even and if possible, as description suggests "enclosed ingranite"

## Request and captured context

```json
{
  "context": {
    "current_room": "8343",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8343"
  },
  "created_at": "2026-11-17T20:20:08Z",
  "description": "make this rooms floor more even and if possible, as description suggests \"enclosed ingranite\"",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "7f36a6f490f92594eb09b1fed1530bf2",
  "rooms": [
    {
      "authored": {
        "centre": [
          462,
          -57.25
        ],
        "frame": "",
        "size": [
          1,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          462,
          -57,
          13.277853012085
        ]
      },
      "key": "mume:2297987",
      "map_id": "8343",
      "mmapper_cell": [
        462,
        -60,
        0
      ],
      "name": "Animal Pen"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T20:20:14.090Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Worker 2026-12-01 (branch mapedit/land-rest-1201): left open: an even floor is the land solve, block B7; "enclosed in granite": the pen's east, south and west are already cliff sides (readings.json, MAPEDIT.91), but the land falls away round it (side facts: down 6 south, 19 east); setting it into the land (heights_hand `set_in`) would raise its neighbours by that much, so it waits on B7.

## Map-edit package 2026-12-21

A cause outside the map data is filed as FIX.1372 (What a reading says about a side does not reach the side's pieces).

## 2026-12-27

Released: waits on FIX.1372 (a reading's side kind does not reach the pieces; too wide for one rule without the user's look, 2026-12-24) and on the land solve for an even floor.

## Independent review 2026-12-27 · 2d566aa76cb0 · indemma-reviewer-a3ae2d44

- reviewer: indemma-reviewer-a3ae2d44
- model: opus
- day: 2026-12-27
- sha: 2d566aa76cb0
- verdict: land
- check: test_height_grid.py
- remaining: after the bake: level floor, fence with gate on the north, pictures
- source: side-session notes: review-1342-941-813.md
- recorded_by: 6403b04e-c62a-49a2-ae8c-4093629084d1

## The user's words 2026-12-27

The user, 2026-12-27, in the map edit session, about 8343 Animal Pen: "That place - animal pen, nextto slag pit, S all E, all S, near the hut. Fix this place PLEASE. Let it have a proper piece of land? or at least let it have some proper FLAT piece of land? LEt its properties stand where they belong, not hand half falling into the abyss. Add some proper fences, they keep their animals here"

## Independent review 2026-12-28 · 98fd3333d699 · indemma-reviewer-ac171a76

- reviewer: indemma-reviewer-ac171a76
- model: opus
- day: 2026-12-28
- sha: 98fd3333d699
- verdict: land
- check: test_front_stair_plates.py, test_height_grid.py
- remaining: Pictures after the next bake: level yard, fence and granite, trough and hay on the ground
- source: review-941-pen-land.md
- recorded_by: 6403b04e-c62a-49a2-ae8c-4093629084d1

## After the bake

Built at 98fd3333d6: the pen takes a whole cell (461.75, -57.5), In a Valley 8288 the south half of its cell; planes_region.level_core() keeps the floor of a level_floor room level to one point from its edge (by calculation 10 by 10 units here; before, 10 by 2). Post and rail between the granite on east, south and west, trough and hay on the floor. Only the bake proves the land and the drops. Look at: `#view pen0:8343:orbit:0:0.6:30`, `#view pen40:8343:orbit:40:0.9:30`, `#view pen180:8343:orbit:180:0.9:35`, `#view penE:8343:eyes:90`, `#view penS:8343:eyes:180`, `#view penW:8343:eyes:270`. Check: even floor to the fence, no fence or rock floating or sunk, no rock underside over the drop, the gate way free, the hut still at its door, 8288 whole. `found.json` `bake/rects` still holds the old 8343 rectangle. Undo: the 8343 and 8288 lines of the spec mapedit-20261227-animal-pen-land.

## Independent review 2026-12-28 · 30a16fe59c72 · indemma-reviewer-ac171a76

- reviewer: indemma-reviewer-ac171a76
- model: opus
- day: 2026-12-28
- sha: 30a16fe59c72
- verdict: land
- check: test_front_stair_plates.py, test_height_grid.py
- remaining: Pictures after the next bake
- source: review-941-pen-land.md
- recorded_by: 6403b04e-c62a-49a2-ae8c-4093629084d1

## Pictures after the bake, 2026-12-28

Good: level yard, rail fence between the rocks, trough, hay, free gate, hut at its door; small gaps beside the rocks remain. pen0, pen180, penE, penS, penW. arch storage/rented/results/main-1228-083721-3955778 (main deb2541994)

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
