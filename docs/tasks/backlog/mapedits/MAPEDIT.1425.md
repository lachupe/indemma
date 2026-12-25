---
id: "MAPEDIT.1425"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b929cc166cc19244a13c20cd35a4a30a"
requested_at: "2026-12-10T23:04:06Z"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1425 — ground should have it's place - like 1/3 of the space. The window may be expanded a bit more to the 

## Request and captured context

```json
{
  "context": {
    "current_room": "3854",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3854"
  },
  "created_at": "2026-12-10T23:04:06Z",
  "description": "ground should have it's place - like 1/3 of the space. The window may be expanded a bit more to the lower part of the window too",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 115284,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        3053,
        23.69,
        -345.67
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "b929cc166cc19244a13c20cd35a4a30a",
  "rooms": [
    {
      "authored": {
        "centre": [
          217,
          -12
        ],
        "frame": "space:fornost-erain",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          217,
          -12,
          0
        ]
      },
      "key": "mume:8172304",
      "map_id": "3854",
      "mmapper_cell": [
        217,
        -12,
        0
      ],
      "name": "By the Gate"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-10T23:04:16.167Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading 0) and tilts down about 46 degrees, standing roughly 24 units up. The player is in or looking at room 3854 "By the Gate", which is the only captured room and the viewed room.

**What is drawn:**
- **Ground:** Grey-brown cobblestone covers most of the frame, about 75-80% of it, with a gently wavy, uneven surface. It is darker toward the bottom edge.
- **Bottom-left:** A crenellated stone wall segment with battlement-like blocks.
- **Bottom-centre:** A stone gate or archway with a dark, lower cobbled area inside it, partly cut off by the bottom edge.
- **Right:** A pale stone wall runs diagonally toward the bottom right. Beyond it lies a flat, dark grey surface, and a recessed window or niche with bars sits at the top right of that wall.
- **Top-right:** Wooden structures with two black vertical posts and hanging yellow sacks.
- **Top-left:** A stone building corner with an arch.
- **Top-centre:** A cluster of bushes or a small tree, and a thin post or signpost.
- **Figures:** A player (a cyan ring marks the player's position) at centre. Two figures labelled "Dúnadan soldier" stand to the right of centre. A third figure sits near the bottom-right wall.

**What looks wrong against the request:**
- The ground takes roughly 75-80% of the frame, not about one third. The request asks for the ground to take about 1/3 of the space.
- The bottom of the window is taken by the gate structure and the dark cobbled area, and the frame is cut off there. The request asks for the window to expand further into the lower part.

**Also seen:**
- The dark grey flat area beside the right wall looks like an unfinished or unlit surface.
- The wall at bottom-centre appears semi-transparent.
- The third figure near the bottom-right wall looks faded and may be clipping into the wall.
- The ground shows wavy distortion.

**Likely target:** Room 3854 "By the Gate" (map id 3854). I am fairly sure, since it is the only captured room and the viewed room. The ground and the bottom-of-window issues are the parts the request most likely points at.

_Read at intake on 2026-12-11 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1425.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1378 (Inventory window: the ground list opens too small, and the window should reach lower), and this ticket waits for it.

## Outcome 2026-12-24: met

Its cause was FIX.1378, whose fix is on main (package nb1233 or before, checked 2026-12-24). Waits for a picture of this place.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
