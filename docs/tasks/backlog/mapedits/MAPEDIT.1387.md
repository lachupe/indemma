---
id: "MAPEDIT.1387"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "06d2f22a1ccdde6bd6fba35d018905d9"
requested_at: "2026-12-08T21:19:09Z"
closed: "2026-12-12"
---

# MAPEDIT.1387 — This does not loow like a battlement, has no exit down either. Why is it marked as a miniature btw? 

## Request and captured context

```json
{
  "context": {
    "current_room": "6563",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "6563"
  },
  "created_at": "2026-12-08T21:19:09Z",
  "description": "This does not loow like a battlement, has no exit down either. Why is it marked as a miniature btw? all 3 rooms are full size",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 238910,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 1.6,
      "looking_down_degrees": 21.9,
      "position": [
        5407.1,
        28.95,
        461
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "06d2f22a1ccdde6bd6fba35d018905d9",
  "rooms": [
    {
      "authored": {
        "centre": [
          364,
          -62
        ],
        "frame": "space:fortress",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "",
        "position": [
          364,
          -62,
          3.54076075553894
        ]
      },
      "key": "mume:8870944",
      "map_id": "6563",
      "mmapper_cell": [
        365,
        -62,
        0
      ],
      "name": "On the Battlement"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T21:19:15.393Z"
  }
}
```

## What the picture shows

**View:** The camera looks roughly north (heading about 2°) from high above, tilted about 22° down. The viewed room is "On the Battlement" (map id 6563), and the player stands near its centre.

**What is drawn:**
- **Ground:** A single large, flat, square slab of olive-green ground fills the centre of the view. Its front edge is a pale beige band, and beneath it a dark void is visible, so the slab looks suspended.
- **Player:** A small figure stands near the middle of the slab, with a cyan selection ring at its feet.
- **Arrow:** A small pale down-pointing arrow sits on the slab, left of and behind the player. It appears to be an exit marker pointing down.
- **Surroundings:** Dense conifers and broadleaf trees surround the slab on the left, right and far side. The ground around it is pale sandy grey with scattered boulders. A hill with a rocky outcrop rises at the top centre. A grey cobblestone wall appears in the bottom-left corner.
- **Walls, doors, stairs, buildings, water, labels:** None are visible on the slab. No battlement walls, crenellations or parapet edges appear.

**What looks wrong against the request:**
- The slab has no battlement features (no walls, merlons or railing), which matches the complaint that it does not look like a battlement.
- The down arrow is drawn on the slab, which conflicts with the request's statement that there is no exit down. It may be a stale or misplaced exit marker.
- Relative to the player figure and the trees, the slab is very large. This fits the complaint that the room is marked as miniature when it should be full size, but the picture alone cannot prove the room's real size.
- **Also seen:** The slab's front edge hangs over a dark recess, so it looks floating or sunken. The rendering is otherwise clean.

**Likely target:** Room 6563, "On the Battlement" (the viewed and current room). I am fairly sure of this, since it is the only captured room. The request names three rooms, but only 6563 appears in the context, so I cannot identify the other two. The camera position (x 5407) is far from the room's display position (x 364), so the frames may differ; I am not certain how they relate.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1387.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
