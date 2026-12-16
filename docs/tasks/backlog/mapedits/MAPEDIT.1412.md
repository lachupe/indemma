---
id: "MAPEDIT.1412"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f77db5835760e8af6a6eb5dbd762365b"
requested_at: "2026-12-08T22:05:58Z"
landed: "62ba87491e16 2026-12-09"
asked_user: "2026-12-16 62ba87491e16 b462eef45fc077ea the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.1412 — when i stand in this room the door W N is drawn, see the screenshot and next ticket

## Request and captured context

```json
{
  "context": {
    "current_room": "2426",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "2426"
  },
  "created_at": "2026-12-08T22:05:58Z",
  "description": "when i stand in this room the door W N is drawn, see the screenshot and next ticket",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 277064,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 359.6,
      "looking_down_degrees": 33.9,
      "position": [
        2179.54,
        6.23,
        667.48
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "f77db5835760e8af6a6eb5dbd762365b",
  "rooms": [
    {
      "authored": {
        "centre": [
          161,
          -62
        ],
        "frame": "space:small-street",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          162,
          -76,
          0.508065223693848
        ]
      },
      "key": "mume:16689405",
      "map_id": "2426",
      "mmapper_cell": [
        161,
        -62,
        0
      ],
      "name": "Small Street"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T22:06:04.870Z"
  }
}
```

## What the picture shows

**View:** The camera is above open grass, looking north (heading 359.6°) and tilted about 34° down, at height 6.2. The viewed room is Small Street (map id 2426), and the player marker stands on the grass in the middle of the frame, roughly in the room.

**What is drawn:**
- **North (far, top of frame):** a low band of grey boulders and a brown wooden structure at the top centre. Dark tree shapes sit at the top right.
- **Ahead, centre:** a small wooden-roofed post or well, left of centre, on open green-grey grass with lighter dirt patches.
- **Left (west, far):** a low, broken stone wall section. A thatched hobbit house with a round wooden door in a stone frame sits at the left edge, with round windows beside the door.
- **Centre-far:** a thatched house with a round wooden door, a round window to its right, and a stone chimney.
- **Right (east, far):** a long, low thatched house with a dark recessed doorway at its left end, three round windows and a chimney.
- **Left edge:** a wooden fence running diagonally and then along the bottom. A thin path runs along the right side, edged by a hedge.
- **Bottom right:** a pile of broken logs and wood, partly off-frame.

**What looks wrong against the request:** The request says the W and N doors should be drawn. The visible doors all face the camera (south), and I cannot see a clearly marked door on the west or north faces. Whether that is a fault is a guess, since the faces are partly hidden.

**Also seen:** The left thatched roof overlaps the middle house's roof and wall. The bottom-right logs look unattached to any ground.

**Likely target:** Small Street (map id 2426), the viewed and current room. I am fairly sure of the room, but only somewhat sure which exits the request means. The "next ticket" it mentions is not in the context, so I cannot check it.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1412.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
