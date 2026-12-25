---
id: "MAPEDIT.1448"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7aa302c3473f69f62e892d3ea065cc2f"
requested_at: "2026-12-12T02:20:09Z"
follows: "MAPEDIT.1431"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1448 — Oh, that square thingie and the others are stalactites and stalagmites?!

## Request and captured context

```json
{
  "context": {
    "current_room": "5609",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5609"
  },
  "created_at": "2026-12-12T02:20:09Z",
  "description": "Oh, that square thingie and the others are stalactites and stalagmites?!",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "4379b54355cfab0849d82025f365675ff56024773ce1e650e7f08b1c4215bfae",
    "source": "map"
  },
  "picture": {
    "bytes": 54484,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 101.3,
      "looking_down_degrees": -5.5,
      "position": [
        4832,
        -7.65,
        509
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "7aa302c3473f69f62e892d3ea065cc2f",
  "rooms": [
    {
      "authored": {
        "centre": [
          328,
          -67
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          1,
          1
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          328,
          -67,
          -2
        ]
      },
      "key": "mume:13678238",
      "map_id": "5609",
      "mmapper_cell": [
        331,
        -71,
        0
      ],
      "name": "Underground Crypt"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-12T02:20:15.371Z"
  }
}
```

## What the picture shows

**1. View:** The camera is at the room's position, looking east (heading about 101°, slightly south of east), tilted about 5° downward, with a 72° field of view. The player is in Underground Crypt (map id 5609), the only captured room and also the current and viewed room.

**2. What is drawn:**
- **Ground:** Rough, uneven rock floor in dark grey-brown, with a few small loose stones and a low rounded boulder on the right.
- **Walls:** Large dark rock walls on both sides. The left wall is a broad rock face; the right wall curves in close to the camera. Above is a dark, unlit void with a rocky ceiling edge.
- **Props (main subject):** Several square, light tan blocks with vertical streaks:
  - A large one in the near centre, standing on the floor, with a stepped top.
  - A shorter one on the right near the floor.
  - A smaller one at the left, low near the floor.
  - Several smaller blocks at mid-height on the far walls, and one or two near the back. These look attached to the rock face rather than hanging from a visible ceiling.
- **Figures, water, doors, stairs, labels:** None visible.

**3. What looks wrong against the request:** The request asks whether these are stalactites and stalagmites. The blocks are uniform-width rectangular prisms with flat tops, not tapering, pointed or rounded cave formations. The near centre block also has a stepped top. The elevated blocks on the walls do not visibly connect to a ceiling, so they look like they are stuck to the rock face.

Also seen: the rock textures are dark and low-contrast, the far blocks are partly lost in shadow, and the sky area is a flat black void where the cave roof should be.

**4. Likely target:** Underground Crypt (5609), most likely its cave prop pieces. Confidence is high that the request concerns this room, since it is the only one captured. The exact prop objects are a reasonable guess.

_Read at intake on 2026-12-12 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1448.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Map-edit package 2026-12-21

A fresh picture comes first; no fix is filed yet. 5609, 2026-12-12: "Oh, that square thingie and the others are stalactites and stalagmites?!" Read: `make_shapes()` in `src/runtime/world/cave_formation_draw.gd` adds each kind's shape once and never makes it again, also when it was a stand-in while the file loaded. FEAT.664 landed after the picture. Take 5609 on a cold start. If square boxes are still there, file it: the drawer waits for a stand-in and makes the shape again.

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. code unchanged: cave_formation_draw.make_shapes() appends each shape once, stand-in or not (code read only) Owed: a picture after the next bake (cold-start mapedit1448:5609:eyes:0; if squares remain file a FIX).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
