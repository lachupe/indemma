---
id: "MAPEDIT.1724"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "deac315b15cba26d6d6d1fc49ef1d9d9"
requested_at: "2026-12-29T01:06:20Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "MAPEDIT.1598"
---

# MAPEDIT.1724 — looks like there is an opening in the wall to the west.

## Request and captured context

```json
{
  "context": {
    "current_room": "11512",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11512"
  },
  "created_at": "2026-12-29T01:06:20Z",
  "description": "looks like there is an opening in the wall to the west.",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 275438,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 257.3,
      "looking_down_degrees": 29.5,
      "position": [
        3018.97,
        25.63,
        2554.32
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "deac315b15cba26d6d6d1fc49ef1d9d9",
  "rooms": [
    {
      "authored": {
        "centre": [
          212,
          -195.25
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          212,
          -195,
          0
        ]
      },
      "key": "mume:10772416",
      "map_id": "11512",
      "mmapper_cell": [
        212,
        -196,
        0
      ],
      "name": "Main Street"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T01:06:26.700Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks west-southwest (heading 257°) from high above and to the east, tilted down about 29°. The viewed room is Main Street (map id 11512), which is also the current room. The player stands in the courtyard near the bottom centre, marked by a small dark figure on a teal ring.

**2. What is drawn:**
- **Ground:** Large grey-brown flagstone paving fills the centre and foreground, with darker damp patches toward the left.
- **Building (centre, mid-distance):** A stone block with grey walls, dark narrow windows, a terracotta tiled roof and a chimney. Its front faces the camera.
- **Left of the building:** A row of tall stone columns standing on the paving.
- **Short wall stub:** A low grey wall segment stands beside the building's left (south) side, separate from it, with a gap between them.
- **Far side:** A high crenellated grey city wall runs across the back and down the left, ending at a round tower at top left.
- **Foreground left:** A large dark-roofed building with a chimney and small windows, close to the camera.
- **Foreground right:** A pale stone pillar or wall edge at the bottom right.
- **Labels:** A bug-report text box at lower centre reads "...s like there is an opening in the wall to the west." The room text reads "Exits: north, east, south."

**3. What looks wrong against the request:**
- The request says there is an opening in the wall to the west. The captured room lists no west exit, so a west wall opening would be a mismatch. The west side of the room should stay a wall unless the room data is wrong.
- The west wall itself is not clearly visible as open in the picture. The gap that stands out is between the short wall stub and the building's left side.
- **Also seen:** The short wall stub looks detached from the building, leaving a gap. The stub may be a stray piece.

**4. Likely target:** Main Street, map id 11512 (confidence high for the room). Within it, the most likely piece is the short wall stub beside the building, with the gap to its west or south (confidence low to medium, since the west wall itself is not clearly open in the image).

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1724.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by MAPEDIT.1598

The same report of the user, already built there and handed over for the bake of 29 December
