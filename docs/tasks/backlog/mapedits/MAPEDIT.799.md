---
id: "MAPEDIT.799"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c8968efcadf069023c0a4c9f30080266"
requested_at: "2026-11-15T00:04:08Z"
closed: "2026-11-17"
---

# MAPEDIT.799 — the pond is not a pond here, terrain broken, floor broken

## Request and captured context

```json
{
  "context": {
    "current_room": "84",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "84"
  },
  "created_at": "2026-11-15T00:04:08Z",
  "description": "the pond is not a pond here, terrain broken, floor broken",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c8968efcadf069023c0a4c9f30080266",
  "rooms": [
    {
      "authored": {
        "centre": [
          31,
          -47
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          31,
          -47,
          0
        ]
      },
      "key": "mume:12080617",
      "map_id": "84",
      "mmapper_cell": [
        29,
        -47,
        0
      ],
      "name": "A Big Pond"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T00:04:19.232Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Diagnosis and fix (mapedit/799-pond, 2026-11-15)

84 A Big Pond (SHALLOW, "not huge, just big enough for children to play in") is a member of the Dwarven Halls instance
(MAPEDIT.164), east of A Small Park 17652. The halls have more than one storey, so the frame stands on a land of its own
(bake/frame_land.py, FEAT.231), and that land made the pond a body: water over the room's whole square, its bed a square pit
1.5 down with straight sides, and the body's sheet hid the room's own floor (FrameLandFile.sheet_room()). The floor's shader
already draws a lone pond round inside its room with banks (WaterRooms.pool_shape(), as in the world and in one-storey
instances), but it was hidden: a square sheet of water in a square hole.

Class: frame-land bodies of a room whose own floor draws it as a lone pool or creek's run: 2 on the shipped bake
(84 in the Dwarven Halls, 117730 in Bree); after: 0. Lone pools whose floor does not blend with grounds round it
(5406, 60182, 22531: no cell grounds) keep their body, as their floor draws no pool either.

Fix at the source, one rule: WaterRooms.floor_pool() (the pool a floor draws) is what MapTerrain gives the shader and what
the edge bake marks in the frame rows as `pool` (WaterRooms.mark_pools()); bake/frame_land.py's is_water() makes no body of such a row, so
the land lays the room at its floor and the floor draws the pond. Rule test: tests/test_frame_land.py LonePool (fails the
old way). Undo: revert the branch. Bake steps: edges, sides.

Preview (storage/tmp/preview-mume3d-m799/capture, 84-play, 117730-play): both ponds round inside their rooms with grass and
earth round them, at the floor's level, no pit. Left as it is: east of the halls (84's east side has no room) the frame's own
land is a flat plate with straight edges against the mountains' surround; that is the instance land's near band and backdrop
(FEAT.257), not this ticket's.
