---
id: "MAPEDIT.924"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e0c8fcb72d6d42372c5156fcb7e532bb"
requested_at: "2026-11-17T14:23:49Z"
implementers: ["75445278-6c3c-41e9-bb69-b3ba2dc3a467", "mapedit-924"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.924 — when going down in this room, the char goes into the lower room, but from its SOUTHERN exit leading 

## Request and captured context

```json
{
  "context": {
    "current_room": "4732",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "4732"
  },
  "created_at": "2026-11-17T14:23:49Z",
  "description": "when going down in this room, the char goes into the lower room, but from its SOUTHERN exit leading into it from above",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e0c8fcb72d6d42372c5156fcb7e532bb",
  "rooms": [
    {
      "authored": {
        "centre": [
          247,
          -64
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          247,
          -64,
          1.92510187625885
        ]
      },
      "key": "mume:15156454",
      "map_id": "4732",
      "mmapper_cell": [
        247,
        -64,
        0
      ],
      "name": "An Old Stone Wall on a Hillside"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T14:23:54.947Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Epic: FEAT.272 (exits down and up), 2026-11-17


## Fix 2026-11-22 (branch fix/broken-ground, hand-over; the user's look pending)

Cause: MUME's way down from 4732 leads to 17756 Pass through the Weather Hills, the room beside it to the south, whose way up
leads to another room (4733) and whose NORTH exit leads back to 4732. The walk took the arrival as "came from up" (the opposite
of the step's way) and brought the body out of 17756's own way up, the way to 4733, at the far side of the room. Fix:
FarWays.way_back(): the way of the room arrived in that leads back to the room left (the opposite where it does, else a side
that does); a way down or up arriving by a side walks in by that side's door (Walker.walk_into(), came_in_by()). Test:
tests/arrival_spots_smoke.gd (made-up map). Not seen in a picture (a walk, not a still). Runtime only, no bake.

## Verification 2026-11-25: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> the way down from 4732 still reads as a dark ramp running north into the lower room's south side (the same complaint), with a dark brown block standing on the ramp and grey pyramid rock pieces either side

Look at: room 4732 down and side-south views: the way down should lead straight below, not into the lower room's southern exit

Pictures:
- <storage>/ticket-shots/2026-11-25-0347/MAPEDIT.924/4732-play-south.png
- <storage>/ticket-shots/2026-11-25-0347/MAPEDIT.924/4732-side-south.png
- <storage>/ticket-shots/2026-11-25-0347/MAPEDIT.924/4732-up.png
- <storage>/ticket-shots/2026-11-25-0347/MAPEDIT.924/4732-down.png
- <storage>/ticket-shots/2026-11-25-0347/MAPEDIT.924/4732-overview.png
- <storage>/ticket-shots/2026-11-25-0347/MAPEDIT.924/4732-close.png

## Fix 2026-11-25 (branch fix/solo-batch-1, solo batch; decided alone, the user away: "make decisions. fix things")

What was wrong at the cause: 4732's way down leads to 17756, the room beside it to the south, and 17756's way back is its
north exit, not a way up. So the way down IS the side between the two rooms. The ways between storeys (GroundWays.plan())
still laid it as a way over the ground of its own: a ramp cut into the ground from 4732 into 17756, with a block on it,
beside the open side that is the real way. The 11-22 fix only moved where the walk comes out.

Fix (one rule, every such pair on the map): where a way up or down joins two rooms that also have a compass exit between
them across their shared side, the way is that side. The land between them is the way, as for a level exit, and no piece
stands on it; the rooms keep their arrows. Code: GroundWays.side_joined(), plan() gives piece "arrow", chosen_by "side".
Test: tests/way_placement_smoke.gd (a made-up pair of rooms).

Pictures (preview bake, off screen): `<storage>/solo1-shots/r1/4732-play.png`, `4732-wide.png`, `17756-play.png`: open
ground from 4732 down into 17756, no ramp, no block. The cut faces just south of 17756 are the step up to 4733 (its own way up),
not this way. Runtime only, no bake data changes.

## Amendment 2026-11-25: a mapped door keeps its piece

The side rule broke presentation_smoke ("Vertical mapped door receives a hatch"; the verifier's bisect, report 20261125-074242):
its room 10 goes down to 8 through a hidden door named "stonehatch", and 10's west side is also 8. Decision (the coordinator,
2026-11-25): a mapped door on the way (the DOOR flag or a door's name, either way) is part of what the map and the hand choose, so
SideWays.mark() skips such a way (SideWays.mapped_door()) and the door keeps its piece. Branch fix/sideways-door.


## Verification 2026-11-26: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Failed before. Still pictures cannot show where the character arrives after going down. 4732 shows several sunken pits with stairs and black upright slabs on the grass; which pit is the way down, and its side, is unclear.

Look at: walk down from 4732 and check the arrival side in the lower room; the black slabs on the grass around 4732

Pictures:
- <storage>/ticket-shots/2026-11-26-0419/MAPEDIT.924/4732-play-south.png
- <storage>/ticket-shots/2026-11-26-0419/MAPEDIT.924/4732-side-south.png
- <storage>/ticket-shots/2026-11-26-0419/MAPEDIT.924/4732-up.png
- <storage>/ticket-shots/2026-11-26-0419/MAPEDIT.924/4732-down.png
- <storage>/ticket-shots/2026-11-26-0419/MAPEDIT.924/4732-overview.png
- <storage>/ticket-shots/2026-11-26-0419/MAPEDIT.924/4732-close.png

Pipeline 2026-12-01 (ticket cleanup): branch fix/solo-batch-1 gone (2026-12-01); back to the open pool.

## Session 2026-12-23

ALREADY MET on main @ 240a21927b, no code change. Cause of the complaint: the body came out of 17756's own way up (to 4733, at its south side). Fixed 11-22: FarWays.way_back() gives north for 4732 down to 17756 (17756 north leads to 4732, its up leads to 4733; map data), and Walker.walk_into() starts the body at 17756's north door. Baked ways.json.gz: 4732 down is arrow only, so the ramp and block of the 11-25 check are not planned. Read in code and data, not seen in motion: a still cannot show it. Views: walk down from 4732; tests/arrival_spots_smoke.gd. Left to see: the body jumps from where it stood in 4732 to a point just north of the shared side, then walks in.

## Status 2026-12-23

Worked on today, see the outcome noted above. Owed: a picture after the next bake.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
