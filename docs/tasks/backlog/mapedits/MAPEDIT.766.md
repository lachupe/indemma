---
id: "MAPEDIT.766"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "bed570d080877c46d8ea435bbede22f0"
requested_at: "2026-11-14T18:33:44Z"
closed: "2026-11-27"
---

# MAPEDIT.766 — this instance is flickering as hell to the north west of here. I can see a paved road, huge one

## Request and captured context

```json
{
  "context": {
    "current_room": "13240",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13240"
  },
  "created_at": "2026-11-14T18:33:44Z",
  "description": "this instance is flickering as hell to the north west of here. I can see a paved road, huge one",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "bed570d080877c46d8ea435bbede22f0",
  "rooms": [
    {
      "authored": {
        "centre": [
          296,
          -191
        ],
        "frame": "space:ost-in-edhil",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:ost-in-edhil",
        "position": [
          296,
          -191,
          1
        ]
      },
      "key": "mume:7926665",
      "map_id": "13240",
      "mmapper_cell": [
        299,
        -190,
        0
      ],
      "name": "Northwest Corner of a Broken Rampart"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T18:34:02.190Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Flicker 2026-11-22 (branch fix/broken-ground, hand-over; the user's look pending)

Found: the way down of 13241 (NW of 13240) is a stair model, and the way's lining still drew its dark floor under it,
flush with the model's lowest treads (105 fighting faces). Fix: a way's lining draws no floor where a stair model stands in it.
Left (not fixed): 13241's descent and 13277's ascent BOTH draw a stair model for the same pair (RoomLayout.one_drawer(): ends on
two storeys each draw their part), 5155 triangles each, seen together here; and the models' bottoms rest on 13277's ground.
Probe: `tools/deck_surfaces_probe.gd --rooms=13240` (faces of two meshes within 0.03 of each other): before
`storage/tmp/brokenground/fights.txt`, after `fights_after.txt` (arch). Runtime only, no bake.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Paved cobble slabs still float in the fog north and north-west of 13240, and a long brown slab rises from the room's north-east corner.

Look at: 13240-play-north, 13240-play-west, 13240-overview

Pictures:
- <storage>/tmp/shots-ef78-b3/MAPEDIT.766/13240-play-north.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.766/13240-play-west.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.766/13240-side-north.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.766/13240-side-west.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.766/13240-overview.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.766/13240-close.png

## Fix 2026-11-22 (branch fix/visual-3, hand-over; the user's look pending)

- The paved strips north and north-west ("flickering as hell ... a paved road, huge one"): the House of Mirdain's footprint ground
  (LocalSpaceRoot.build_ground(), 5 x 6 paved cells at -4.63, x 4248-4328) in the plane of Ost-in-Edhil's frame land (FrameLand, base
  -4.6 less UNDER_ROOM): the two fought. A frame with a land of the bake's is now the ground of every footprint in it, as the world's
  land is in the world. Runtime.
- The tall brown slab at the north-east corner: FrameLand's earth face (x 4344, 0 to 4.6, 3 cells north) round a plateau at wall-top
  height: the rampart rooms 13238 and 13239 (storey 1) spread their floor two cells out of the town. A wall top (bake/frame_land.py
  wall_top(): rampart, battlement, parapet, wall walk, wall in the name, not beside or in it; WALL_TOP_HAND for misreads) spreads no
  floor past its sides (decided by Fable, 2026-11-22: word-based, not every raised room). Open points at 4.5 or more in the frame:
  240 -> 0. Bake (frame land). Test: tests/test_frame_land.py WallTops. Wall tops in all frames: 33 rooms (Lorien's walls, Grey Havens,
  Last Bridge, Old Castle ...); Troll Warrens' Narrow Walls and Marble Wall excluded by hand.
- The big flat fog-coloured plane is the frame land's base (-4.6) past the town, in the instance's distance fog: by design, not changed.
