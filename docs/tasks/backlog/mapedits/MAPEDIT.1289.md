---
id: "MAPEDIT.1289"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d1cac1b443cbc48d0e8a4d398394f982"
requested_at: "2026-11-28T01:06:36Z"
closed: "2026-12-02"
---

# MAPEDIT.1289 — windows to the north are not really fitting the setting of the underground!

## Request and captured context

```json
{
  "context": {
    "current_room": "13399",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13399"
  },
  "created_at": "2026-11-28T01:06:36Z",
  "description": "windows to the north are not really fitting the setting of the underground!",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 22320,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 6.4,
      "looking_down_degrees": 37.4,
      "position": [
        4874.91,
        30.79,
        2016.13
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "d1cac1b443cbc48d0e8a4d398394f982",
  "rooms": [
    {
      "authored": {
        "centre": [
          331,
          -158
        ],
        "frame": "space:hall-of-celebration",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:hall-of-celebration",
        "position": [
          331,
          -158,
          -1
        ]
      },
      "key": "mume:1278328",
      "map_id": "13399",
      "mmapper_cell": [
        331,
        -158,
        0
      ],
      "name": "Hall of Celebration"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T01:06:42.445Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks north (heading about 6° east of north, so the view is nearly straight north) from a height of about 31 units, tilted about 37° downward. The viewed room is Hall of Celebration (map id 13399), and the player stands near the centre of the hall, marked by a small lit figure.

**2. What is drawn:**
- **Ground:** dark brown flagstone floor across the whole hall, lit by a warm light pool around the figure at centre.
- **North (far) wall:** a long carved stone wall running across the top of the picture, with a row of pointed-arch recesses at roughly regular spacing. Each recess looks like a tall window with a dark interior. Near the right end, a larger dark arched opening sits in the wall.
- **East (right) side:** a row of tall pale columns with capitals, leaning diagonally toward the camera, and a further wall edge beyond them.
- **West (left) side:** a stone wall with panels and recessed arches, fading into darkness.
- **Centre-foreground:** a dark pillar with a lantern-like top standing on a base.
- **Figure:** a small lit figure at centre, the player or a mob.
- **North beyond the wall:** a narrow arched passage leading further north, with pale walls and a second arched gate.

**3. What looks wrong against the request:** The request says the windows to the north don't fit the underground. The arched window-like recesses in the north wall, at roughly x 390, 540, 745, 810 and 875 along the top of the picture, are the windows in question. They should be replaced with solid wall or an underground-appropriate feature; the request doesn't say which.

Also seen:
- A flat grey unrendered area fills the bottom-left corner, and a grey rectangle sits on the left floor near x 535, y 548.
- A pale yellow-green wedge at the top-right corner looks like geometry outside the hall.
- The north wall's large dark arch near x 970 may be a second opening.

**4. Likely target:** The north wall of Hall of Celebration (13399), with the arched recesses as the pieces most likely meant. I am fairly confident (about 80%) about the room, and moderately confident (about 65%) that the arched recesses are the windows the player means.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1289.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
