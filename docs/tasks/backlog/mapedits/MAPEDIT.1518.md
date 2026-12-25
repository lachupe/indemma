---
id: "MAPEDIT.1518"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6b40d931a12a8b86394aed375a6fa8f3"
requested_at: "2026-12-20T18:23:13Z"
verification: {"visual": "From 117091 looking northwest, the lower right window on 117693 has one frame. A planned wall owns its openings, and unplanned buildings keep their windows."}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Check room_windows_smoke and compare legacy slots with planned windows"
deep_check: "Return from the reverse approach and compare with the supplied camera"
landed: "cc159cf77cc9 2026-12-22"
review: {"reviewer": "independent review for the acceptance page, 2026-12-24", "model": "claude-sonnet-5-6", "day": "2026-12-24", "sha": "95d38da78bdd", "verdict": "land", "check": ["room_windows_smoke"], "remaining": "no picture of the window", "source": "<storage>/verify-queue/review-accept-1224.md", "landed": "cc159cf77cc9 2026-12-22", "topic": {}, "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
implementers: ["House kit"]
asked_user: "2026-12-24 cc159cf77cc9 aa920af9e096b5ac the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1518 — double window, lower right window on the frontal side

## Request and captured context

```json
{
  "context": {
    "current_room": "117091",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117091"
  },
  "created_at": "2026-12-20T18:23:13Z",
  "description": "double window, lower right window on the frontal side",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 172554,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 317.8,
      "looking_down_degrees": -14.2,
      "position": [
        -51,
        3.22,
        16
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "6b40d931a12a8b86394aed375a6fa8f3",
  "rooms": [
    {
      "authored": {
        "centre": [
          241,
          -111
        ],
        "frame": "space:bree",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          241,
          -111,
          0.347826093435287
        ]
      },
      "key": "mume:6790524",
      "map_id": "117091",
      "mmapper_cell": [
        241,
        -111,
        0
      ],
      "name": "Old East Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-20T18:23:20.312Z"
  }
}
```

## What the picture shows

**View:** The camera stands at the south-east corner of the scene, looking northwest (heading 317.8°) and tilted about 14° down, at a height of about 3.2. The viewed room is Old East Road (map id 117091). The camera position (-51, 3.2, 16) is not the room's position (241, -111), so the camera may not be inside that room.

**What is drawn:**
- **Ground:** grey-beige cobblestone in the foreground, with a raised dark paving edge along the house base. Sand-coloured ground lies to the right and far left.
- **Main building (centre):** a two-storey half-timbered house with a steep gable and a yellow-brown thatched or tiled roof. The walls are cream plaster with dark brown beams. The base is grey stone blocks.
- **Frontal wall (left face, toward camera):** an upper window at centre-top, a single lower window at centre (about x 730), and a small lower window at left (about x 565). Each window is a single pane with a brown frame.
- **Right wall:** a single lower window (about x 1085) and a small window further right (about x 1185).
- **Left side:** a dark slate-grey building with a yellow-roofed green shed and a brown door.
- **Props:** a dark iron lantern on a post at right, wooden frames and a gallows-like structure at far left, and buildings on the far right and far horizon.
- **Sky:** clear blue.

**What looks wrong against the request:**
- The request asks for a double window at the lower right window on the frontal side. The lower window on the frontal face (about x 730, y 460) is a single window, not a pair. Nothing in the picture is a double window.
- The lower window on the right wall (about x 1085) is also single.

**Also seen:**
- Nothing else looks broken. The walls, base and roof meet cleanly. There are no gaps or floating pieces.

**Likely target:** Old East Road (117091) is the only captured room and the viewed room, so it is almost certainly the subject. I am fairly sure the building is the one the request means. Which face counts as "frontal" is a guess; I think it is the left face with the gable, since it faces the camera.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- From 117091 looking northwest, the lower right window on 117693 has one frame. A planned wall owns its openings, and unplanned buildings keep their windows.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1518.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Prototype 0e6903c6d2 gives accepted plans ownership of windows. Check both sides of the lower right opening. Keep individual visual acceptance pending.

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture shows the window: 117091-player is a distant oblique view of the whole town from outside it and 117091-overview is a top-down view of roofs; neither shows the front of 117693 from 117091.
Missing view: room 117091 at eye height looking north-west at the front of 117693, its lower right window
Capture plan: 019a6bd0c7f56a8d22d63e0edd26e2617efbad464ece4ce9d76329b4eb76d198

## Independent review 2026-12-24 · 95d38da78bdd · independent review for the acceptance page, 2026-12-24

- reviewer: independent review for the acceptance page, 2026-12-24
- model: claude-sonnet-5-6
- day: 2026-12-24
- sha: 95d38da78bdd
- verdict: land
- check: room_windows_smoke
- remaining: no picture of the window
- source: <storage>/verify-queue/review-accept-1224.md
- recorded_by: 98eadd96-ad25-5797-8023-ee0843e66119

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
