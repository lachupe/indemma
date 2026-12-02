---
id: "MAPEDIT.1327"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "96bd1bc3c4c487443194261fe6822b3b"
requested_at: "2026-12-01T23:34:34Z"
landed: "159f2e74f873 2026-12-02"
stage: "user"
stage_note: "forced to the user without verifier pictures by the user, 2026-12-02: \"Please, force this.\" (the tickets waiting for a screenshot)"
---

# MAPEDIT.1327 — Look at this, the houses do not cover the sides they are no approachable from at all. The map is not

## Request and captured context

```json
{
  "context": {
    "current_room": "112717",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "112717"
  },
  "created_at": "2026-12-01T23:34:34Z",
  "description": "Look at this, the houses do not cover the sides they are no approachable from at all. The map is not readable.",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 105248,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0.7,
      "looking_down_degrees": 51.1,
      "position": [
        1072.3,
        71.75,
        336.98
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "96bd1bc3c4c487443194261fe6822b3b",
  "rooms": [
    {
      "authored": {
        "centre": [
          93,
          -53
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
          93,
          -53,
          1.47588312625885
        ]
      },
      "key": "mume:14206975",
      "map_id": "112717",
      "mmapper_cell": [
        93,
        -53,
        0
      ],
      "name": "Junction in the Path"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-01T23:35:03.961Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading 0.7°) from about 72 units up, tilted 51° down, with a 40° field of view. The viewed room is Junction in the Path (map id 112717). The small round marker near the centre of the picture, where the cobbled path bends, is probably the player's position, though that is a guess.

**What is drawn:**
- **Ground:** Mostly green-grey grass, with brown dirt around the centre and bare earth to the east. Faint pale grid lines mark room borders.
- **Path:** A grey cobbled road runs from the top centre south, bends east through the middle, then curves south-west toward the bottom centre.
- **Buildings:** Timber-framed houses with thatched or shingled roofs sit at the north-west, centre-north, and east. Larger wooden sheds stand in the centre-left, centre-right, and south-east, with the largest near the bottom right of the centre.
- **Walls and fences:** A low stone wall runs along the west and south-west. A hedge line crosses the north-centre. A brown fenced yard lies at the north-east, next to a farm plot with crop rows at the far east.
- **Props and figures:** Small rocks and a grey boulder at the south-west, a barrel or pot near the centre, a small animal in the north-east yard, and a dark animal beside the hedge. No text labels are visible.

**What looks wrong against the request:**
- The request says the houses do not cover the sides they cannot be approached from. In the picture, the visible walls look solid and closed. I cannot see door or opening shapes on the faces that front the path, so the approach sides are not shown.
- The grid lines run through the building footprints, especially the centre-left and bottom-right houses. Buildings do not sit cleanly inside single tiles.

**Also seen:** The stone wall at the south-west has a visible break, and the house cluster to the north-west sits partly over the boundary line.

**Likely target:** Junction in the Path (112717) and the houses on its tile borders. I am fairly sure of the room, since it is the only captured room, but I cannot tell which specific house the request means.

_Read at intake on 2026-12-02 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Root cause (2026-12-02)

Covered by FIX.793 (one owner per stretch; T4 "a hold names its taker"): the side is held by a miniature, house model, gem or instance icon that does not span it, and nothing closes the rest. Fix it there, not per room; close this map edit when that ticket's verification on this room passes. Filed 2026-12-02 from the root-cause folder (storage/rootcause-2026-12-02, the doors analyst's REQ list).
