---
id: "MAPEDIT.1718"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1fa8a09ec1ba391578bcd754aa71bfea"
requested_at: "2026-12-29T00:58:18Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "MAPEDIT.1590"
---

# MAPEDIT.1718 — the block to the south is just missing

## Request and captured context

```json
{
  "context": {
    "current_room": "11525",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11525"
  },
  "created_at": "2026-12-29T00:58:18Z",
  "description": "the block to the south is just missing",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 253904,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 292,
      "looking_down_degrees": 51.6,
      "position": [
        3058.75,
        47.95,
        2542.07
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "1fa8a09ec1ba391578bcd754aa71bfea",
  "rooms": [
    {
      "authored": {
        "centre": [
          215,
          -193
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          215,
          -193,
          0
        ]
      },
      "key": "mume:1549380",
      "map_id": "11525",
      "mmapper_cell": [
        215,
        -193,
        0
      ],
      "name": "The Black Moon Street"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:58:24.719Z"
  }
}
```

## What the picture shows

**1. View:** The camera is high (about 48 units up) and tilted about 52° down. It looks toward heading 292°, between west and north, so north is roughly up-left of the screen and south is toward the bottom of the picture. The viewed room is The Black Moon Street (map id 11525), and the player's position marker sits near the centre-bottom of the frame.

**2. What is drawn:**
- **Ground:** grey-beige cobblestone street runs through the middle. A grassy patch with some dirt lies to the left of centre, and a green-yellow area fills the lower-left.
- **North/far side (top of view):** a stone arched bridge crosses a teal canal. Stone walls and windowed buildings line the far bank.
- **West (left):** a large brown-tiled roof and stone building block the left edge, with windows.
- **East (right):** a big tan-roofed building with a sloped roof fills the right half, with a teal water channel along its lower edge.
- **Middle:** a smaller dark-roofed stone building stands beside the street, with a short wall and a doorway.
- **South (bottom of view, near the player):** open cobblestone continues directly south of the player marker. No building block shows in that strip. Only a dark roof edge appears at the lower-left, and a small stone object sits further down-left.
- **Labels:** the room name and exits are drawn in the top-left overlay, and the minimap shows surrounding room labels.

**3. What looks wrong:** The request says the block to the south is missing. The picture agrees: the ground directly south of the player is empty cobblestone where a building block would be, and the room's exits line lists only north, east and west, with no south exit. Whether a block should appear there is not shown in the picture.

Also seen: the minimap shows many dense, crossing exit lines around this area, which could be arrows standing for exits rather than walls.

**4. Likely target:** The Black Moon Street (11525). Confidence is moderate (about 65%) that the missing piece is the block south of this room. This is a guess from the view, because the picture does not show the room's full south side clearly.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1718.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by MAPEDIT.1590

The same report of the user, already built there and handed over for the bake of 29 December
