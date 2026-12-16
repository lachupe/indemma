---
id: "MAPEDIT.1374"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1972efa73523695ea7f3716b158dc05b"
requested_at: "2026-12-08T20:40:37Z"
landed: "62ba87491e16 2026-12-09"
asked_user: "2026-12-16 62ba87491e16 e8ad9e298212163f the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.1374 — make the icon smaller a a bit more to the east

## Request and captured context

```json
{
  "context": {
    "current_room": "120584",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120584"
  },
  "created_at": "2026-12-08T20:40:37Z",
  "description": "make the icon smaller a a bit more to the east",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 307080,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 353.2,
      "looking_down_degrees": 44.5,
      "position": [
        3026.82,
        39.05,
        1147.52
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "1972efa73523695ea7f3716b158dc05b",
  "rooms": [
    {
      "authored": {
        "centre": [
          215,
          -105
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
          215,
          -105,
          2.31742525100708
        ]
      },
      "key": "mume:8689817",
      "map_id": "120584",
      "mmapper_cell": [
        215,
        -105,
        0
      ],
      "name": "Hills before a Gate"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T20:40:48.858Z"
  }
}
```

## What the picture shows

1. **View:** A high, steep view looking down about 44.5 degrees, with the camera heading about 353 degrees (almost due north, so north is up on the picture). The camera is high above the ground. The player appears to be in or looking at room 120584 "Hills before a Gate", but the camera position (x 3026, z 1147) is far from that room's display position (215, -105), so the framing is uncertain.

2. **What is drawn:**
   - **Ground:** Olive-green grass with scattered tufts, with a bare brown dirt clearing around the centre-right buildings. Pale brown dirt tracks run east-west across the upper half and curve in from the north.
   - **Centre-right:** A long thatched hut with a dark grey roof, and a smaller thatched outbuilding in front of it to the south. A wooden fence or rack with a grid of dark squares sits on the north side of a small yard, with a grey stone or barrel-like object inside it.
   - **Centre:** A small dark figure with a teal marker at its feet, standing at the west edge of the yard. This is most likely the icon the request refers to.
   - **Left:** A large dark grey rock slope with a flat ledge, and a few small dark stones.
   - **Top:** Grey boulders and rock outcrops along the upper edge, with small bushes and a horse-like figure with a cart at the top left.
   - **Bottom and right:** Dense dark-green bushes south of the buildings, a tree to the north-east of the hut, and a tree at the left of the clearing.

3. **Against the request:** The request asks to make the icon smaller and move it a bit east. The icon is the small dark figure with the teal marker, just west of the yard's wooden fence, near (835, 510) in the picture. It appears about as large as the surrounding props, so shrinking it is consistent with the request. Nothing else is clearly wrong.
   - **Also seen:** A small greenish marker at the bottom left (around 45, 800) and a few dark stones near the bottom centre (around 560–620, 830–890) that may be unrelated props.

4. **Likely target:** The icon at the west edge of the yard, in room 120584 "Hills before a Gate". I am fairly sure about the icon's location, but only moderately sure it belongs to this room, because the camera is far from the room's position.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1374.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
