---
id: "MAPEDIT.1343"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ff97811e37aa116e7485b14449fb887c"
requested_at: "2026-12-01T22:05:34Z"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1343 — East is actually more or less mapped. It should be at least an instance entrance

## Request and captured context

```json
{
  "context": {
    "current_room": "112138",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "112138"
  },
  "created_at": "2026-12-01T22:05:34Z",
  "description": "East is actually more or less mapped. It should be at least an instance entrance",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 267186,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 2.1,
      "looking_down_degrees": 53.2,
      "position": [
        9149.66,
        57.46,
        479.75
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "ff97811e37aa116e7485b14449fb887c",
  "rooms": [
    {
      "authored": {
        "centre": [
          598,
          -63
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
          598,
          -63,
          2.88298225402832
        ]
      },
      "key": "mume:3617950",
      "map_id": "112138",
      "mmapper_cell": [
        598,
        -54,
        0
      ],
      "name": "Tangled Marshlands"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-01T22:05:46.531Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading about 2°, so the top of the picture is north and the right side is east) from high above, tilted about 53° down. The player marker, a small red figure in a cyan ring at about the centre, stands in the viewed room, Tangled Marshlands (map id 112138).

**What is drawn:**
- **Ground:** Mostly olive and mossy green grass, with sandy-brown patches to the left and lower left.
- **Centre:** A dark, faded grey-green stone ridge runs east-west across the upper middle. Dark bushes and dead-looking trees sit below it.
- **Centre-south:** A column of dark square tiles runs north-south from the player marker down to the bottom edge, with a white arrow at each end.
- **Upper left:** A second dark tile column runs north from about (420, 280) to the top, with arrows at each end.
- **East (right side):** A grey, layered rock outcrop with a brown ridge along its top. Boulders and trees surround it.
- **Lower right, about (1195, 735):** A dark, grated rectangular object with a cyan downward arrow, possibly a gate, door or stair.
- **Labels:** A grey label reading "NOT MAP..." (probably "NOT MAPPED") sits at about (870, 465), just east of the player marker.

**What looks wrong against the request:** The request says the east is "more or less mapped" but should be at least an instance entrance. The east side in the picture shows a "NOT MAP" label and no clear entrance tile. The dark grated object at lower right is the only candidate for an entrance, and it is at the picture's edge, far from the viewed room. The dark tile columns with arrows look like exit or path markers rather than room floor.

**Also seen:** Arrows standing for exits are visible at the ends of both tile columns. The dark tile columns may be unfinished or floating path markers.

**Likely target:** Only Tangled Marshlands (112138) is captured. The eastern area the request refers to is not among the captured rooms, so I cannot name a room for it. The lower-right grated object is my best guess for the instance entrance (low confidence).

_Read at intake on 2026-12-02 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1365 (An exit known but not mapped cannot stand as an entrance), and this ticket waits for it.

## Outcome 2026-12-24: met

Its cause was FIX.1365, whose fix is on main (package nb1233 or before, checked 2026-12-24). Waits for a picture of this place.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
