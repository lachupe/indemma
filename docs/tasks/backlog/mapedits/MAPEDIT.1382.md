---
id: "MAPEDIT.1382"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3703f3a2838494c2502e11ebd5cd64e8"
requested_at: "2026-12-08T21:14:47Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1382 — doors are broken

## Request and captured context

```json
{
  "context": {
    "current_room": "118096",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118096"
  },
  "created_at": "2026-12-08T21:14:47Z",
  "description": "doors are broken",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 170898,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 330.9,
      "looking_down_degrees": 20.3,
      "position": [
        3054.08,
        11.13,
        671.4
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "3703f3a2838494c2502e11ebd5cd64e8",
  "rooms": [
    {
      "authored": {
        "centre": [
          249,
          -92
        ],
        "frame": "space:fields-of-combe",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          216,
          -76,
          1.11497831344604
        ]
      },
      "key": "mume:8419838",
      "map_id": "118096",
      "mmapper_cell": [
        249,
        -92,
        0
      ],
      "name": "Log Collection Area"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T21:14:58.104Z"
  }
}
```

## What the picture shows

**View:** The camera stands high and far off, looking down about 20° toward the north-northwest (heading 331°). The viewed room is 118096 "Log Collection Area", which should be the translucent building near the centre of the picture. The camera is about 11 units up.

**What is drawn:**
- **Centre:** A ghosted, semi-transparent building with a lit cream-coloured interior. Its walls and floor are faint, with stair-like grey slabs at the lower left. The front (south-facing, toward the camera) has a bright, glowing opening near its right-hand end, with a dark gap beside it.
- **Right (east) of the building:** A tall, narrow, upright orange-brown slab standing free on the ground, about one room-width from the building's east end. It has a faint vertical seam.
- **Front (south) and south-east:** A low, dark wooden fence or wall line running along the ground toward the right.
- **Ground:** Dark, dusty earth around the building; green grass to the east and south-east.
- **Background:** Wooden log cabins at left and upper centre, trees, and hills to the north.
- **Overlay:** A thin white outline runs from the lower left of the building, along its south side, and out to the right. It looks like a selection or path outline, not geometry.

**What looks wrong against "doors are broken":**
- The front doorway of the building (south-facing, near the bright opening) appears as an open, unframed gap with no visible door leaf. This is the most likely broken door, but I cannot tell whether the door is missing or merely hidden by the ghosting.
- The upright orange slab east of the building looks like a door-shaped object standing away from the wall. If it is meant to be a door, it is misplaced. This is a guess.

**Also seen:** The building walls are semi-transparent, and grey stair slabs sit at the lower left. The fence line does not clearly meet the building.

**Likely target:** Room 118096 "Log Collection Area" (the viewed and current room). I am moderately sure of this, since the request names doors and the building is the only room-scale structure at the centre. I am less sure which specific door is meant; the south-facing front opening is the best guess, and the orange slab is a weaker one.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1382.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.1239 covers it; this place is in its note of 2026-12-21.

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. 118096 N: leaf is now a mannish kit door 2.9x3.3 in a mannish gate frame, shed model on the far face; flanks 0/0. The earlier triage fact (field gate 0.28 high) is stale. 118095 E|118096 W is an open gate frame with no leaf Owed: a picture after the next bake (FIX.1239; log-yard-door:118096:orbit:0:0.6:8).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
