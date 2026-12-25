---
id: "MAPEDIT.1345"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f3ea1614ade3ca27015b2a23ea9f1ad5"
requested_at: "2026-12-01T22:32:32Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1345 — platform has to be higher, like twice

## Request and captured context

```json
{
  "context": {
    "current_room": "14631",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "14631"
  },
  "created_at": "2026-12-01T22:32:32Z",
  "description": "platform has to be higher, like twice",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 212054,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 165.1,
      "looking_down_degrees": 20.9,
      "position": [
        5122.95,
        53.83,
        2079
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "f3ea1614ade3ca27015b2a23ea9f1ad5",
  "rooms": [
    {
      "authored": {
        "centre": [
          347,
          -168
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "",
        "position": [
          347,
          -168,
          7.33826065063477
        ]
      },
      "key": "mume:3760966",
      "map_id": "14631",
      "mmapper_cell": [
        348,
        -168,
        0
      ],
      "name": "In the Tree"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-01T22:32:41.560Z"
  }
}
```

## What the picture shows

**View:** The camera looks roughly south (heading 165°, slightly east of south) and tilts about 21° downward. It stands high above the terrain, so the scene is seen from above and in front. The viewed room is 14631, "In the Tree" (display height about 7.3), and the player's figure stands on it. The viewed room is the centre of the picture.

**What is drawn:**
- **Centre:** A pale grey-white flat platform, the room's main surface, with a small dark figure (the player) standing on its right-centre.
- **Below the platform's front edge (south, nearer the camera):** A tan-brown sloped wedge or ramp runs diagonally from lower-left to the platform's edge. It looks like a ledge or incline, not a vertical wall.
- **Behind and around the platform (north/far):** A dark, shadowed rock mass and a dense dark-green tree canopy with trunks. Canopy surrounds the platform on the left, top and right.
- **Right of the platform (east):** A dark vertical rock face goes down to the lower ground.
- **Left and far sides:** Large grey-brown cliffs with pale paths, sparse trees and a dark boulder.
- **Ground at the bottom:** Pale grey-green open terrain with scattered rocks and small trees.
- **Labels:** A yellow "CLIMB" label with an arrow sits above the platform's centre. A yellow outlined path or exit line runs from the platform up toward the upper right. The distant labels "Fangorn" (top centre) and "Isengard" (top right) are region names, not room content.
- **Overlay:** A semi-transparent dithered dark box surrounds the room area, which looks like a selection highlight.

**What looks wrong against the request ("platform has to be higher, like twice"):**
- The pale platform appears to sit only a little above the tan slope at its front edge. Against the request it should be about twice as high above the ground below it. I can't measure the exact height from the picture, so this is an estimate.

**Also seen:**
- The dark shadowed box overlay and the dithered edges may obscure the platform's underside.
- The yellow exit line and the "CLIMB" arrow are drawn over the canopy and the platform's edge.

**Likely target:** Room 14631, "In the Tree" (the viewed and current room). I'm fairly confident (about 80%) this is the room the request refers to, since it is the only captured room and it contains the platform. The specific piece is most likely the platform surface itself, though that is a guess.

_Read at intake on 2026-12-02 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1354 (A room stacked over another counts its storey from the ground, not from the floor under it), and this ticket waits for it.

## Status 2026-12-23

Checked in the baked data of today: it looks met. 14631 36.69 over 14702 32.09 = 4.6 (was 1.34), FIX.1354 in bake. Guard: bake/tools/verify.py storey_seats Owed: a picture after the next bake (look: tree:14631:orbit:165:0.36:30).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
