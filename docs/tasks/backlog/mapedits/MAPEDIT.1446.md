---
id: "MAPEDIT.1446"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1eefc66a3b25d5b156472615fb4baa76"
requested_at: "2026-12-12T02:17:52Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1446 — The height is still wrong. eastern room must be raise, room E S lowered. They should be SAME HEIGHT

## Request and captured context

```json
{
  "context": {
    "current_room": "103154",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "103154"
  },
  "created_at": "2026-12-12T02:17:52Z",
  "description": "The height is still wrong. eastern room must be raise, room E S lowered. They should be SAME HEIGHT",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "4379b54355cfab0849d82025f365675ff56024773ce1e650e7f08b1c4215bfae",
    "source": "map"
  },
  "picture": {
    "bytes": 146158,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 97,
      "looking_down_degrees": 24.9,
      "position": [
        4727.02,
        26.26,
        618.63
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "1eefc66a3b25d5b156472615fb4baa76",
  "rooms": [
    {
      "authored": {
        "centre": [
          324,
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
          324,
          -74,
          1.08058762550354
        ]
      },
      "key": "mume:4403180",
      "map_id": "103154",
      "mmapper_cell": [
        324,
        -74,
        0
      ],
      "name": "Forest by the Temple Wall"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-12T02:17:58.468Z"
  }
}
```

## What the picture shows

**1. View:** The camera is elevated and tilted down about 25°, looking roughly east (heading 97°, slightly south of east). Its field of view is 40°. The player's figure, with a cyan ring under it, stands near the bottom centre of the picture. The viewed room is 103154 ("Forest by the Temple Wall"), and the context says the player is in it. Its display position (324, -74, 1.08) is far from the camera position (4727, 26, 618), so the frames may differ. Treat the room-to-picture match as uncertain.

**2. What is drawn:**
- **Ground:** Pale tan-brown dirt in the foreground and left. Green grass rises toward the right and back.
- **Near the player (centre):** A grey stone ruin with a small tower and a dark doorway, to the north-east of the figure.
- **Right of centre (east, mid-distance):** A raised mound with a sandy, orange-tan textured top and steep sides. A pale ramp-like strip runs from it up-left toward the stone ruin.
- **Left (west):** A grey rocky slope and cliff band, with boulders and a stone path.
- **Props:** Scattered trees and shrubs throughout, dark stumps or blocks near the player's feet, and a dark brown patch by a tree on the right-centre.
- **Figures:** Only the player, at bottom centre.
- **Labels:** None visible.

**3. What looks wrong against the request:** The request says the eastern room should be raised and the room to the east-south lowered so they match. The sandy raised mound to the east sits visibly above the surrounding grass and the stone ruin's ground, which fits the "eastern room too low/high" complaint only loosely. Because only one room (103154) was captured, I cannot confirm which room is "E S" or what height each should have.
- **Also seen:** A dithered, semi-transparent dark square near the centre-right tree (around the middle of the picture, right of the player), which looks like a rendering artifact or a missing tile. The sandy mound's edges look cut off or stepped, and it appears to float slightly above the grass.

**4. Likely target:** The sandy raised mound to the east is the most likely piece the request points at, at about 40% confidence. The ruined stone building near the player, which belongs to the viewed room, is the other candidate. I cannot name the other room of the pair, since it is not in the context.

_Read at intake on 2026-12-12 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1446.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Cause found 2026-12-21, still open: needs bake code

Rooms, by the exits: the eastern room is the temple's outside cell (325,-74), behind 103154's east door; E then S is Among the Ruins 5705. The earlier fix HS.990 (5705 at 11.5, 2026-12-11) raised only 5705; the temple's cell stayed at its neighbours' mean, because the bake then ignored stands: room on a portal that is not the front. MAPEDIT.1463 (68715f704e) removed HS.990 and laid the cell at 5705's floor. In the current bake heights.json has both at 7.1494, but the drawn ground (height_fine.bin) is still about 4.5 in the west of the temple's cell and 6.2 in much of the east, against about 6.3 to 8.0 in 5705's core. Cause of the 4.5, from the code and matching sizes, not proved by a bake: bake/planes/planes_faces.py door_openings() (the floor = planes[rid][0] line) holds a building front's opening at the front room's floor, 103154's 4.5117 + 0.05, 11 units deep and 6.5 either side for a chapel; it does not read the space's ground_room. The 6.2 part is not traced. No hand key states this level, so no spec was written and no data changed. Needed: door_openings(), and probably the surface's door_area() and the front's seat, take the ground_room's floor for a front whose space has one, with a decision on how 103154's door meets a pad 2.6 higher.

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1349 (A house's opening is levelled to its room's own floor, not to the ground room it stands on), and this ticket waits for it.

## Status 2026-12-23

Checked in the baked data of today: it looks met. same data: temple cell 7.1 = 5705 floor 7.15; 103154 (4.5) climbs to it at its east edge, as FIX.1349 intends Owed: a picture after the next bake (look: temple:103154:orbit:0:0.6:40).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
