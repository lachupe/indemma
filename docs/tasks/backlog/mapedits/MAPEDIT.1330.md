---
id: "MAPEDIT.1330"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c521d06ecc502a2793e307ff2dcad891"
requested_at: "2026-12-01T20:53:24Z"
---

# MAPEDIT.1330 — this room must ne higher and actually above previous, its a tower

## Request and captured context

```json
{
  "context": {
    "current_room": "11450",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11450"
  },
  "created_at": "2026-12-01T20:53:24Z",
  "description": "this room must ne higher and actually above previous, its a tower",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 38082,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 15.7,
      "looking_down_degrees": 18,
      "position": [
        3345.77,
        19.47,
        2241.7
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "c521d06ecc502a2793e307ff2dcad891",
  "rooms": [
    {
      "authored": {
        "centre": [
          236,
          -172
        ],
        "frame": "space:old-guardpost",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:old-guardpost",
        "position": [
          236,
          -172,
          0.434782594442368
        ]
      },
      "key": "mume:3038659",
      "map_id": "11450",
      "mmapper_cell": [
        232,
        -176,
        0
      ],
      "name": "Atop the Tower"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-01T20:53:30.697Z"
  }
}
```

## What the picture shows

**View:** The camera looks north-northeast (heading 15.7°, with north up on the map) from about 19 units above ground, tilted 18° downward at a 40° field of view. The viewed room is 11450, "Atop the Tower," which the player is probably standing in. Its display position is at ground level (y ≈ 0.43).

**What is drawn:**
- **Left (west) block:** A walled paved room with grey-brown stone tiles. Its walls are low and dark on the west and south sides, and a taller back wall on the north side has an arched wooden door with a stone surround and a small cap on top.
- **Centre-front:** A white down-arrow sits on the paved floor just east of the wall, and a white up-arrow sits on the left paved area near the south wall. These are exit markers, not geometry.
- **Right (east) block:** A second paved area, lit, with a small figure (the player or an NPC) near its middle. Olive bushes border its north, east and south edges.
- **Ground:** Flat olive-green terrain with scattered grass tufts and a grey sky band. Two faint labels ("Fornost" and "Weathertop") appear at the top edge of the view.
- **Heights:** Everything sits on one flat level. Nothing rises above the surrounding ground.

**What looks wrong against the request:**
- The request says this room must be higher than the previous one and is a tower. In the picture, room 11450's floor is flush with the neighbouring ground and the paved areas. There is no raised tower body, no stair or step up, and no extra storey. Its display height is 0.43, essentially the same as ground level. It should sit clearly above the room below it.
- The up-arrow is drawn on the floor, which fits an up exit, but nothing above it shows the tower the exit should lead to.

**Also seen:**
- A dark, slightly shadowed grey patch on the left floor near the south wall.
- Bushes overlap the east paved edge and partly cover the floor boundary.
- The west wall ends abruptly at the top right of the left block.

**Likely target:** Room 11450 "Atop the Tower" (mume:3038659). I am highly confident. It is the only room captured and it is the viewed room. The "higher" problem is most likely its vertical position in the map, not a fault in this picture.

_Read at intake on 2026-12-02 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.
