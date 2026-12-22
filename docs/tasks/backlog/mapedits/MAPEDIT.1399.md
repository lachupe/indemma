---
id: "MAPEDIT.1399"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "61f3cd800488577a623a0080e15ec532"
requested_at: "2026-12-08T21:42:49Z"
closed: "2026-12-12"
---

# MAPEDIT.1399 — comooon, make this wall one wooden palisade and gate. as in the movie! override the bushes here

## Request and captured context

```json
{
  "context": {
    "current_room": "117095",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117095"
  },
  "created_at": "2026-12-08T21:42:49Z",
  "description": "comooon, make this wall one wooden palisade and gate. as in the movie! override the bushes here",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 98142,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 87.2,
      "looking_down_degrees": 58.6,
      "position": [
        3363.97,
        25.31,
        1216.73
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "61f3cd800488577a623a0080e15ec532",
  "rooms": [
    {
      "authored": {
        "centre": [
          237,
          -111
        ],
        "frame": "space:bree",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          237,
          -111,
          0
        ]
      },
      "key": "mume:3030095",
      "map_id": "117095",
      "mmapper_cell": [
        237,
        -111,
        0
      ],
      "name": "Outside the West Gate of Bree"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T21:42:55.942Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands east-northeast of the room, high and tilted down about 59°, looking roughly east (heading 87°). The player's room, 117095 "Outside the West Gate of Bree", is the viewed room and sits at the centre of the frame, on the dirt road where the selection ring is.

**2. What is drawn** (far = east at top, near = west at bottom, left = north, right = south):

- **Ground:** Pale green grass on both sides. A sandy dirt area fills the far gap. A darker dirt road runs from the bottom centre up to that gap, with dirt patches on it.
- **Walls:** A grey stone wall runs along the left (north) side from the bottom edge up to the building. A second stone wall runs down the right (south) side from mid-frame to the bottom right.
- **Gate area:** Two wooden structures on log stilts with plank roofs stand either side of the road gap. A small cart or crates sit between them, and dark shadows fall under them.
- **Building:** A large grey-roofed building with dark wooden walls fills the top left, on the north side.
- **Bushes:** Olive-green hedges run along the north wall and fill the foreground of the road gap on both sides. More bushes and a tree sit on the south side, next to rocks.
- **Water:** A dark blue flat area lies on the north side, west of the stone wall.
- **Figure:** The player's figure stands on the road, with a cyan selection ring.

**3. What looks wrong against the request:**

- The request asks for the wall to become a wooden palisade and gate. The stone walls on both sides are still stone. The two wooden structures at the gap already look like wooden posts or stands, so a gate may already be partly present.
- The bushes the request wants overridden sit in front of the gap on both sides of the road and along the north wall.
- Also seen: the water plane on the left has stepped, blocky edges. The top-right corner is black and unrendered. A small wooden box sits at bottom right, apparently loose.

**4. Likely target:** Room 117095 "Outside the West Gate of Bree" (map id 117095). I am certain of the room. The stone walls flanking the road are the most likely "wall" to replace (medium confidence). The bushes at the road gap are the most likely "bushes here" (medium confidence).

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1399.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture. Model wish entered in docs/model-requests.md with this ticket number, room and explanation.
