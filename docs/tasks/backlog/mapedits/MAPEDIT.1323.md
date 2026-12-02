---
id: "MAPEDIT.1323"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "930fe13b18516c6f489cba5d53fad761"
requested_at: "2026-12-01T21:10:29Z"
landed: "159f2e74f873 2026-12-02"
stage: "user"
stage_note: "forced to the user without verifier pictures by the user, 2026-12-02: \"Please, force this.\" (the tickets waiting for a screenshot)"
---

# MAPEDIT.1323 — single door in the middle of the field. Read the rooms, there should be a fence or something

## Request and captured context

```json
{
  "context": {
    "current_room": "10236",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "10236"
  },
  "created_at": "2026-12-01T21:10:29Z",
  "description": "single door in the middle of the field. Read the rooms, there should be a fence or something",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 280114,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 43.3,
      "looking_down_degrees": 19.8,
      "position": [
        7510.64,
        25.2,
        94.11
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "930fe13b18516c6f489cba5d53fad761",
  "rooms": [
    {
      "authored": {
        "centre": [
          497,
          -39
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
          497,
          -39,
          2.16117525100708
        ]
      },
      "key": "mume:9522548",
      "map_id": "10236",
      "mmapper_cell": [
        497,
        -39,
        0
      ],
      "name": "Grassland"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-01T21:10:39.507Z"
  }
}
```

## What the picture shows

**View:** The camera looks northeast (heading 43.3°, so north is up-right of the image) from a high oblique angle, tilted about 20° below the horizon at a field of view of 40°. The player's marker is a small red figure with a cyan ring near the centre-left, so the player is probably standing in or next to room 10236 "Grassland". The camera position (7510, 25, 94) is far from the room's display position (497, -39, 2), so this link is uncertain.

**What is drawn:**
- **Ground:** Open green-grey grass with many grass tufts and small flowers, criss-crossed by pale, thin path lines that form a grid. A darker grey-green mound sits behind the door, and a brownish dirt patch lies to the right of the house.
- **Centre:** A free-standing grey arched door, a flat slab standing upright on the grass with no wall on either side. The player figure stands to its left.
- **Right of centre (east/north-east):** A timber-framed house with a red-brown roof, and a few wooden crates or low boxes clustered near it.
- **Far distance:** A dark tree line at the top-left, a scattered grove of trees behind the middle, a round stone tower at the top-right, and hills along the top edge.
- **Props:** Bushes and grass clumps scattered across the field, with a few small dark stones.

**What looks wrong against the request:** The request asks for a single door in the middle of the field, with a fence or similar barrier. The door is present and sits in open field, but there is no fence, wall or enclosure anywhere near it. The door should probably be joined to a fence line, which is missing.

**Also seen:**
- The crates and boxes beside the house look like they sit at the edge of the path grid rather than on a clear boundary.
- A low, dark, flat slab lies in the grass near the bottom-centre, possibly a stray prop.

**Likely target:** Room 10236 "Grassland" is the only captured room, and the door is probably in or near it. I am moderately sure, but the camera-to-room mismatch means I cannot confirm which tile the door belongs to.

_Read at intake on 2026-12-02 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Root cause (2026-12-02)

Covered by FIX.793 (one owner per stretch; T4 "a hold names its taker"): the side is held by a miniature, house model, gem or instance icon that does not span it, and nothing closes the rest. Fix it there, not per room; close this map edit when that ticket's verification on this room passes. Filed 2026-12-02 from the root-cause folder (storage/rootcause-2026-12-02, the doors analyst's REQ list).
