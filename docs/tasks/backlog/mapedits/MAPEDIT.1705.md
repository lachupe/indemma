---
id: "MAPEDIT.1705"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4f095fc0336966b8446c69dcb1e52cb6"
requested_at: "2026-12-29T00:46:45Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "MAPEDIT.1598"
---

# MAPEDIT.1705 — stuff is hanging in the air

## Request and captured context

```json
{
  "context": {
    "current_room": "11540",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11540"
  },
  "created_at": "2026-12-29T00:46:45Z",
  "description": "stuff is hanging in the air",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 227088,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 155.4,
      "looking_down_degrees": 14.3,
      "position": [
        3006.97,
        13.33,
        2423.69
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "4f095fc0336966b8446c69dcb1e52cb6",
  "rooms": [
    {
      "authored": {
        "centre": [
          213,
          -188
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
          213,
          -188,
          0
        ]
      },
      "key": "mume:4217921",
      "map_id": "11540",
      "mmapper_cell": [
        213,
        -188,
        0
      ],
      "name": "Before the North Gate of Tharbad"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:46:52.477Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands in the south-southeast, looking roughly toward south-southeast (heading 155°), tilted about 14° down, at about 13 units high. The viewed room is Before the North Gate of Tharbad (map id 11540), the room the player stands in.

**2. What is drawn:**
- **Ground:** Grey paved stone with some brownish patches. A low stone wall with evenly spaced merlon-like posts runs across the foreground.
- **Centre:** A grey stone enclosure. A tan, flat-topped block sits above and behind a lower wall. Dark, empty rectangular openings sit in the walls: two high ones on the upper block and two low ones on the lower wall. A brown wooden door with an upward arrow is set into the back of the block, with a small dark object on its top edge.
- **Left (west, near):** A stone house with a dark pitched roof, brown-framed windows with blue shutters, and a wooden door.
- **Right (east):** A stone building with a brown-framed window and a grey, dark-tiled roof.
- **Far:** Hazy stone houses and a pale sky.

**3. What looks wrong against the request ("stuff is hanging in the air"):**
- The flat tan roof slab over the central block seems to hover, with no visible wall supporting it at its edges.
- The two high dark openings on the upper block float above the top of the lower wall, with nothing beneath them.
- The upward-arrow door is set into the block's face, with its base well above the ground. It is not clear how it connects to the floor.
- Also seen: the dark rectangles look like holes or voids rather than windows, and the tan slab in front of the door looks like a separate inset floor.

**4. Likely pieces:** The request most likely points at the centre block: the floating roof slab and the high dark openings with the arrow door. Confidence is moderate, since the picture is ambiguous and the room is the only one captured (11540, high confidence).

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1705.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by MAPEDIT.1598

The same report of the user, already built there and handed over for the bake of 29 December
