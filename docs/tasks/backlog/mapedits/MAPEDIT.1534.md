---
id: "MAPEDIT.1534"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e8986ee3e6ebad9677b2d2dc78442b82"
requested_at: "2026-12-25T00:18:37Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
closed: "2026-12-25"
superseded_by: "FIX.1685"
---

# MAPEDIT.1534 — terrain is drawing through the ground

## Request and captured context

```json
{
  "context": {
    "current_room": "93651",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "93651"
  },
  "created_at": "2026-12-25T00:18:37Z",
  "description": "terrain is drawing through the ground",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 185806,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 331,
      "looking_down_degrees": 57.9,
      "position": [
        3552.48,
        14.99,
        2198.64
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "e8986ee3e6ebad9677b2d2dc78442b82",
  "rooms": [
    {
      "authored": {
        "centre": [
          247.8125,
          -172
        ],
        "frame": "",
        "size": [
          0.625,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          248,
          -172,
          0.456021726131439
        ]
      },
      "key": "mume:7600984",
      "map_id": "93651",
      "mmapper_cell": [
        234,
        -182,
        0
      ],
      "name": "Inside a Small Stone Building"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-25T00:18:44.309Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands high and outside the room, looking north-northwest (heading 331°) and tilted about 58° down at the interior of room 93651, "Inside a Small Stone Building". The player is in this room (current_room 93651).

**2. What is drawn:**
- **Ground:** Grey-brown cobbled floor fills the middle and lower half of the view.
- **Walls:** Pale tan stone blocks form the far (north) wall across the top, with terrain sitting behind it. A wall also runs down the left (west) side, and a stone edge runs along the lower right.
- **Doors and openings:** A brown wooden door panel sits in the left wall, roughly mid-frame. No narrow slitted openings are visible in the west wall.
- **Props:** A flat, grey square slab sits near the far wall, centre-left, with a floating "pegs" label and a small down arrow beside it.
- **Terrain outside:** Dark grass, rocks and earth sit above and beyond the north wall, at the top of the frame and along the upper right.
- **Figure:** A small dark figure with a cyan ring stands near the centre-bottom, which is probably the player.
- **Map overlay:** Minimap at top right shows the surrounding rooms.

**3. What looks wrong against the request ("terrain is drawing through the ground"):**
- The outdoor terrain at the top and upper right (dark earth, grass and rock) appears to rise through or over the top of the north wall and the adjacent floor edge, rather than stopping at the room's boundary. This is the most likely place the request refers to.
- The grey "pegs" slab near the far wall looks like a flat piece that sits above or in the floor rather than on it.
- Also seen: the west wall lacks the four slitted openings described in the room text (the context lists them as missing). The wall tops look uneven.

**4. Likely pieces:** Room 93651 ("Inside a Small Stone Building", map id 93651), specifically the north-wall terrain edge and the pegs slab. Confidence is moderate: the terrain intersection is visible in the image, but the exact cause of the clipping is a guess.

_Read at intake on 2026-12-25 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1534.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-25 by FIX.1685

a drawing defect belongs on a FIX (intake rule)
