---
id: "MAPEDIT.1256"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2e20bacc45867c6f4b95c07c1ec36b4f"
requested_at: "2026-11-28T00:20:11Z"
covered_by: "FIX.793"
landed: "97fcf0ea9d09 2026-12-18"
implementers: ["5425ff1c-ac38-4fb9-bb71-3142f3401341", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits", "mapedit-1256"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1256 — this probably is hewn stone, but it needs a better texture then

## Request and captured context

```json
{
  "context": {
    "current_room": "116335",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "116335"
  },
  "created_at": "2026-11-28T00:20:11Z",
  "description": "this probably is hewn stone, but it needs a better texture then",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 13864,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 334.9,
      "looking_down_degrees": -12.9,
      "position": [
        5713.7,
        1.14,
        1053.75
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "2e20bacc45867c6f4b95c07c1ec36b4f",
  "rooms": [
    {
      "authored": {
        "centre": [
          383,
          -101
        ],
        "frame": "space:an-old-grave-chamber",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:an-old-grave-chamber",
        "position": [
          383,
          -101,
          0
        ]
      },
      "key": "mume:3028178",
      "map_id": "116335",
      "mmapper_cell": [
        383,
        -101,
        0
      ],
      "name": "An Old Grave Chamber"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T00:20:21.811Z"
  }
}
```

## What the picture shows

**View:** The camera stands inside the viewed room, 116335 "An Old Grave Chamber", at heading 334.9° (north-northwest, slightly west of north), tilted about 13° downward at human eye height. The camera is low, and the room is very dark.

**What is drawn:**
- **Floor:** Dark brown-grey, smooth, with no visible tiling or stone joints.
- **Ceiling:** Very dark brown, spanning the top of the view.
- **Left (west side of view):** A tall, weathered stone column in the near left, with a wide stepped base and a cracked, mottled surface. Behind it and further right, a thinner carved column with a band of incised ornament at the top and bottom, on a square plinth.
- **Left wall:** Plain, flat, tan-grey, untextured.
- **Centre-right (near):** A very large flat slab or wall panel, lit a dull tan, facing the camera. It is the dominant object. Its edges are clean and its surface is blank.
- **Right (east side of view):** Further flat wall faces, also blank and uniform.
- **Upper right:** A separate darker panel sits above the wall line, reading as an offset ceiling piece.

**What looks wrong against the request:** The request says the room is hewn stone and needs a better texture. The walls, the large central slab and the right-hand faces are plain, uniform colour with no block seams, chisel marks or stone variation. Only the two columns carry any detail. The central slab is the largest untextured surface and the most obvious candidate for the stone texture.

**Also seen:** The upper-right ceiling panel looks offset from the surrounding ceiling, which may be overlapping or misaligned geometry. The central slab's bottom edge meets the floor at an odd angle, so it may be sunken or floating slightly. Both are guesses from a dark image.

**Likely target:** Room 116335 "An Old Grave Chamber", high confidence. The walls and the large central slab are the most likely pieces the request means, with moderate confidence. I cannot tell from the picture whether the columns are meant to stay as they are.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Still simple one color texture.

## Root cause (2026-12-02)

Covered by FIX.793 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1256.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Verification 2026-12-19: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: 116335's walls (116335-player, 116335-close) are still a flat one-colour brown on the west, east and much of the north wall, the same complaint as before ('Still simple one color texture'); only a strip behind the plain beige pedestal shows rock grain

Look at: room 116335, eye height toward the walls

Pictures:
- <storage>/ticket-shots/2026-12-18-164613/MAPEDIT.1256/116335-player.png
- <storage>/ticket-shots/2026-12-18-164613/MAPEDIT.1256/116335-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/MAPEDIT.1256/116335-play-south.png
- <storage>/ticket-shots/2026-12-18-164613/MAPEDIT.1256/116335-overview.png
- <storage>/ticket-shots/2026-12-18-164613/MAPEDIT.1256/116335-close.png

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.793 covers it; this place is in its note of 2026-12-21.

## Session 2026-12-23

Cause (read in code): baked side pieces are drawn by SideKitDraw, which never asked for the hewn kits' stone, so S5a did not reach 116335's walls (hewn kit pieces on all four sides in data/world). Fix: SideKitDraw draws them in the installed hewn rock. Not rendered or tested in Godot. Branch claude/mapedit-1256-7a2cd4 @ 269f01f3fe. Views: 116335 eyes 270/90/0, 6859, 111159, 2905.

## Outcome 2026-12-24: met

On main since package nb1233 (b0bf5cc589, 2026-12-24). Commit 766c52e428, the baked hewn wall is drawn in the hewn stone. Waits for a picture.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
