---
id: "MAPEDIT.1389"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9004a3104b9072058165014774b9c786"
requested_at: "2026-12-08T21:19:52Z"
landed: "62ba87491e16 2026-12-09"
implementers: ["b221754f-a65c-4ac3-ac4e-51e38d9e0832", "mapedit-1389"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1389 — same story, broken exit out. Also does not move on open exit

## Request and captured context

```json
{
  "context": {
    "current_room": "15690",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "15690"
  },
  "created_at": "2026-12-08T21:19:52Z",
  "description": "same story, broken exit out. Also does not move on open exit",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 51622,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 336.5,
      "looking_down_degrees": 34.3,
      "position": [
        5572.62,
        16.35,
        847.13
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "9004a3104b9072058165014774b9c786",
  "rooms": [
    {
      "authored": {
        "centre": [
          383,
          -89
        ],
        "frame": "space:hidden-camp",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          374,
          -87,
          1.77128255367279
        ]
      },
      "key": "mume:14056024",
      "map_id": "15690",
      "mmapper_cell": [
        383,
        -89,
        0
      ],
      "name": "Hidden Camp"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T21:20:07.778Z"
  }
}
```

## What the picture shows

**1. View:** The camera is above and behind the scene, looking north-northwest (heading 336.5°) and tilted down about 34°. The viewed room is Hidden Camp (map id 15690), which is also the current room. The camera's stated position is far from the room's display position, so the framing is only loosely tied to the room. The player's marker sits near the centre of the frame.

**2. What is drawn:**
- **Ground:** dark grey-brown earth across the middle and foreground, with dark grass tufts in the lower foreground and along the left edge.
- **Walls:** a low stone wall runs from the centre-left toward the back. A second wall runs from the back-right, turns, and descends toward the front-right. The walls end at two tall brown wooden pillars or trunks standing in the far back-centre, which leave a gap between the wall ends.
- **Boulders and rocks:** a large tan boulder left of centre, a cluster of rocks at the right-centre and front-right, and scattered small stones.
- **Openings:** a dark hollow at the lower-left and a dark recess at the lower-centre-right, both appearing to be cut into the ground or rock.
- **Props:** a small yellow-tan wooden plank or bench at the upper right, beyond the right wall.
- **Figures:** the player marker, a small figure with a cyan selection ring, at the centre.
- **Background:** a road with white dashed centre lines runs across the back, and a dashed white line runs down the right edge. Dark hills and trees fill the top of the frame.
- **Labels:** two small yellow upward arrows, one at the upper right and one at the far left.

**3. What looks wrong against the request:** The request says an exit is broken and that an open exit does not move the player. The gap between the two wall segments at the back, beside the pillars, is the most likely open exit. The two dark openings may be the other exit candidates. Nothing in the picture confirms which exit is broken.

Also seen: the two yellow arrows float above the ground, apparently standing for exits. The pillars overlap the ends of both wall segments. The dashed road lines are drawn in the air beyond the ground edge.

**4. Likely subject:** Hidden Camp (15690), most likely its back-centre wall gap or the dark openings. Confidence is moderate for the room and low for which specific exit.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1389.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Acceptance 2026-12-17: broken

The user's words (tools/accept.py, 2026-12-17-2211.json):

> Still too small, exit is there, but it's like 0.5 of the doorway

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.1193 covers it; this place is in its note of 2026-12-21.

## Session 2026-12-23

Likely already met, no code change. The way north is a rock door, a 2.7 wide boulder in a 2.7 wide opening. At the 12-17 acceptance an opened boulder rolled only 30 degrees and stayed in front of about half the gap; 46746ed86a (12-22, in main) turns it 90 degrees clear. Read in code and computed, not seen. Needs a look with the door open from 15690 north and 15689 south (tests/door_leaf_fit_smoke.gd). The exit is north, not south.

## Status 2026-12-23

Worked on today, see the outcome noted above. Owed: a picture after the next bake.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
