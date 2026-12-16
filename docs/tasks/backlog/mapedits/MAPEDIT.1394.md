---
id: "MAPEDIT.1394"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "04fd9592e25613fef2874f7693bf38cb"
requested_at: "2026-12-08T21:32:29Z"
follows: "MAPEDIT.1313"
landed: "62ba87491e16 2026-12-09"
asked_user: "2026-12-16 62ba87491e16 3c45d34e6ef8b6a8 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.1394 — i am swimming in concrete or rather road! But i am on a river!

## Request and captured context

```json
{
  "context": {
    "current_room": "11595",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11595"
  },
  "created_at": "2026-12-08T21:32:29Z",
  "description": "i am swimming in concrete or rather road! But i am on a river!",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 166042,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 348,
      "looking_down_degrees": 44.8,
      "position": [
        2996.71,
        18.69,
        2531.25
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "04fd9592e25613fef2874f7693bf38cb",
  "rooms": [
    {
      "authored": {
        "centre": [
          213,
          -192
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          213,
          -192,
          -1
        ]
      },
      "key": "mume:1187936",
      "map_id": "11595",
      "mmapper_cell": [
        218,
        -200,
        0
      ],
      "name": "Under the Bridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T21:32:36.367Z"
  }
}
```

## What the picture shows

**View:** The camera looks north-northwest (heading 348°) and down about 45°, from a high oblique angle. The viewed room is 11595 "Under the Bridge", the room the player is most likely in. Its display position is (213, -192, -1) in space:tharbad.

**What is drawn (viewed room, centre of the picture):**
- **North (far, centre):** A cobbled grey-beige road runs away from the viewer.
- **Centre:** A translucent orange band crosses the view east-west, with a faint grey stone block on it. The block has an arched opening and looks like a bridge pier or gatehouse.
- **West (left):** Dark teal water fills the left side. Dashed white lines run over it north-south. A grey slab with blue double arrows sits over the water.
- **East (right):** Dark teal water also fills the right side, with a dashed line along it. A grey striped slab with blue double arrows sits on the cobbles near the water edge.
- **East-northeast (top right):** Crenellated stone walls and a brown path.
- **Edges:** Boulders line the water edges. A white-walled building fills the top-left corner, with a white post at the top right.
- **South-west (bottom left):** A dark square opening sits in the paving, next to a white-walled structure.

**What looks wrong against the request:**
- The request says the player is swimming in the river, but the room's floor here is cobbled road, and the water lies on both sides of it. The river appears to be drawn as water only at the sides, not under the player's position. This is most likely the wrong ground type on the room's floor, which should be water.
- The orange band across the centre looks like a flat overlay or wrong-terrain tile in the middle of the crossing.
- Also seen: the grey arrow slabs point across the water, which suggests exits that open onto water. A dark hole and floating white posts are also visible.

**Likely target:** Room 11595 "Under the Bridge" (map_id 11595). I am fairly confident (roughly 70%) it is the room with the wrong floor. The water tiles on either side are probably neighbouring rooms, but I cannot confirm their ids from this context.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1394.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
