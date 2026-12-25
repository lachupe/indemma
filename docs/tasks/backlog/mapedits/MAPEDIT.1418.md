---
id: "MAPEDIT.1418"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7572c13127c6774fb088c530b39929f5"
requested_at: "2026-12-09T23:24:53Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1418 — this flying platform looks silly

## Request and captured context

```json
{
  "context": {
    "current_room": "1165",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1165"
  },
  "created_at": "2026-12-09T23:24:53Z",
  "description": "this flying platform looks silly",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 69078,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 210.9,
      "looking_down_degrees": -8.6,
      "position": [
        672,
        4.21,
        627
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "7572c13127c6774fb088c530b39929f5",
  "rooms": [
    {
      "authored": {
        "centre": [
          68,
          -74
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
          68,
          -74,
          0.691024124622345
        ]
      },
      "key": "mume:1248895",
      "map_id": "1165",
      "mmapper_cell": [
        68,
        -74,
        0
      ],
      "name": "Grassy Field"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-09T23:25:13.183Z"
  }
}
```

## What the picture shows

**View:** The camera is at display position (672, 4.2, 627), looking south-southwest (heading 210.9°), tilted down about 8.6°, with a 72° field of view. Its position is well away from the captured room, Grassy Field (1165, at 68, -74), so the view is probably of nearby terrain rather than from inside that room. The viewed room is 1165, which is the only captured room.

**What is drawn:**
- **Ground:** Flat, olive-green grass in the foreground, with clumps of taller green grass and a few dark stones. A patch of brown, dried reed-like grass sits centre-left.
- **Centre, high:** A large, dark green tree canopy hangs in the air above the middle of the view. Its underside sits well above the ground, and no trunk is visible beneath it.
- **Below the canopy:** A thin dark pole or post stands at about the centre, and a small wooden cabin with a pitched roof sits behind it, left of centre.
- **Right:** A dark, gnarled dead tree and a low stone terrace or retaining wall of dark blocks run along the right side. A dark, spiky stump-like sculpture sits on top of the wall.
- **Left and far:** Pale sandstone rock outcrops, scrubby bushes and a hill line.
- **Sky:** Plain blue, no clouds.

**What looks wrong against the request:** The request says "this flying platform looks silly." The likely target is the dark canopy mass hovering in the centre, which appears to float with no visible support, so it reads as a flying platform. Any trunk or support it should have is not drawn.

**Also seen:** The thin pole under the canopy looks disconnected from the canopy above it. The dark stone blocks on the right look like a wall with uneven, overlapping blocks.

**Likely target:** Room 1165 (Grassy Field) is the only captured room, and the canopy is the most probably intended piece. I'm moderately confident (about 60%). The floating canopy, not the cabin or the wall, is the most likely subject of the request.

_Read at intake on 2026-12-10 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1418.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. platform source not found in 1165 data (flowers, bush only); FIX.1120 needs verification Owed: a picture after the next bake (1165:eyes:210.9:0.15 and 1165:orbit:200:0.4:48).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
