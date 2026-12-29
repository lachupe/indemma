---
id: "MAPEDIT.1738"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8f8e06b0a5c0cb5f1f05c61fd20bf977"
requested_at: "2026-12-29T01:13:42Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
follows: "MAPEDIT.715"
closed: "2026-12-29"
superseded_by: "FIX.2248"
---

# MAPEDIT.1738 — well, is this city kit too?

## Request and captured context

```json
{
  "context": {
    "current_room": "17860",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17860"
  },
  "created_at": "2026-12-29T01:13:42Z",
  "description": "well, is this city kit too?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 237816,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 341.7,
      "looking_down_degrees": 24.6,
      "position": [
        3057.35,
        37.41,
        -304.48
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "8f8e06b0a5c0cb5f1f05c61fd20bf977",
  "rooms": [
    {
      "authored": {
        "centre": [
          216,
          -13
        ],
        "frame": "space:fornost-erain",
        "size": [
          1,
          1
        ],
        "storey": 3
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          216,
          -13,
          3
        ]
      },
      "key": "mm:17860",
      "map_id": "17860",
      "mmapper_cell": [
        218,
        -17,
        0
      ],
      "name": "Tower at the Gate"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T01:13:48.565Z"
  }
}
```

## What the picture shows

**1. View**
The camera stands high above the city, looking north-northwest (heading 341.7°, so north is up and slightly left) and tilted about 25° down. It views the courtyard from the top of the tower. The player stands in Tower at the Gate (map id 17860), which is the viewed and current room. The room text says the player is on the battlement, and the only exit is down.

**2. What is drawn**
- **Near left (west, foreground):** a huge dark grey stone wall fills the left edge and blocks much of the view. It is the tower's own masonry, close to the camera.
- **Centre:** a raised, walled plaza with grey cobble and light stone parapets. Inside it, a square dark opening or pit sits to the right, with a small white down-arrow glyph at its mouth. A figure stands in the middle of the plaza.
- **Below and foreground (south):** a sandy-brown plank or wooden-deck surface. It is a different ground material from the cobbled plaza. There is a wooden frame with a cauldron or kettle, and a few dark barrels or pots.
- **Centre-north (far):** a large tan building with a thatched or grey-tiled roof and steep gables. Small windows are set in pale plaster.
- **Left-centre:** a smaller building with a brown roof and stone base, with a doorway in the stone foot.
- **Right (east):** a red-roofed building with a light wall, and a mixed grey and stone courtyard.
- **Left-centre, floating:** a curved brown cloth or banner shape hangs in the air against the tower wall.
- **Labels:** the room name "Tower at the Gate #17860" and its description are drawn as text panels at top-left. The minimap at top-right shows "Fornost" and "Old Fornost" with yellow link lines.

**3. What looks wrong against the request**
The request asks whether this city kit is also used here. Nothing in the request names a specific wrong object, so these are the likeliest points:
- The brown banner at the left-centre appears to float free of any pole or wall. It should be attached to the tower's ramparts, as the room text describes.
- The wooden-deck ground at the bottom does not match the grey cobble of the plaza or the rest of the city.

**Also seen:** the white down-arrow glyph at the pit opening stands in for the "down" exit. The dark stone wall at left is very close to the camera and hides much of the scene. The chat log shows several queued mapedit tickets awaiting an answer.

**4. Likely target**
The request most likely points at the city kit in general, meaning the buildings and ground textures of Fornost. I am moderately sure (about 60%) that the target is the floating banner or the wooden-deck ground in this room (17860). I am less sure which of them the request means.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1738.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by FIX.2248

Towers drawn as hanging floors is that ticket's subject; the room is named in it
