---
id: "MAPEDIT.183"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f48b28e4153740d641bbc72219811576"
requested_at: "2026-10-31T12:00:00Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.183 — This rooms are part of the blue mountains complex, add them to the instance. Actually I think this i

## Request and captured context

```json
{
  "context": {
    "current_room": "102655",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "102655"
  },
  "created_at": "2026-10-31T12:00:00Z",
  "description": "This rooms are part of the blue mountains complex, add them to the instance. Actually I think this is all one big legendhome stat starts E S E of this room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "f48b28e4153740d641bbc72219811576",
  "rooms": [
    {
      "authored": {
        "centre": [
          22.0,
          -44.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          22.0,
          -44.0,
          3.29313850402832
        ]
      },
      "key": "fp:d71269a5abd5",
      "map_id": "102655",
      "mmapper_cell": [
        22,
        -44,
        0
      ],
      "name": "Durin's Hall"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Batch 2026-10-31

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/hand_20261031_blue_mountains.json. space:durin-s-hall-home: Durin's Hall and everything behind it (14 rooms, the Obsidian Corridor home merged in), one hidden legend home behind Marble Archway 17262's west door; 102653/102654 out of the halls (mapedit161 spec). Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

Review round 1 (the user: "it should be just the entrance, doorway or archway"): NOT SOLVED. The home is already a plain door/house at 17262's west (look door; the layout puts the town's roofed house in the free cell 25,-45, footprint_by house). The clump stands at the east wall of 102653 inside the home (the way out to 17262); my guess (a natural-side boulder door) was tried as room fields boundaries east stone and door_looks east stone on 102653 (blue_mountains spec), and a picture (storage/mapedit-batch/2026-10-31/round2/after/102653-play.png) still shows a dark clump at that wall. Cause not found; needs a look at what RoomSides/RoomDoors build there. Visual acceptance: pending, the user's look.

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

Outcome 2026-11-07 (batch e1-blue-mountains, branch mapedit/1107-e1-blue-mountains): the legend home behind Marble Archway 17262 no longer stands a roofed house in the free cell west of the archway: its front Portal states its facing (90, the default), a hand's footprint, so the layout draws no house (space dump: footprint_by house -> none, in the review folder); the way in is the room's side door in the archway the words of 17262 give (archway@west). 102653's east wall shows a plain gap in main's captures; the dark clump of 10-31 was not reproduced (it was probably this house roof). Edited the existing line of space:durin-s-hall-home in tools/place_by_hand/hand_20261031_blue_mountains.json. Undo: drop the facing. Visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): already one hidden legend home on main (hand_20261031_blue_mountains.json); no new edit. Not staged.

Capture rooms: 102655 17262

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261031_blue_mountains.json

## Carried over from MAPEDIT.184 (2026-12-21)

The user, 2026-10-31, from room 17262: "yes, this is one big legendhome. Merge all rooms to the west to this legendhome and preferably 'hide' it from the visible part of the city. Just one home". Capture room 102653 too.

## Status 2026-12-23

Checked in the baked data of today: it looks met. space:durin-s-hall-home is a legendhome of all 14 rooms reachable west of 17262, front 17262 west, no house baked. tests/test_specs_apply.py (hand line only) Owed: a picture after the next bake (none).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
