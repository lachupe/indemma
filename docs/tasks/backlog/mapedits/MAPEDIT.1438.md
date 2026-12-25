---
id: "MAPEDIT.1438"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4045e5125adc3b7097d9ca5fc4f8dcbc"
requested_at: "2026-12-11T12:21:57Z"
landed: "24d2ebd8d58d 2026-12-12"
implementers: ["23f713ed-0ef4-4437-8807-9cd312b29c30", "mapedit-1438"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1438 — and PLEASE remove the archway standing at the side. It is either an archweay in the WALL to the sout

## Request and captured context

```json
{
  "context": {
    "current_room": "5621",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5621"
  },
  "created_at": "2026-12-11T12:21:57Z",
  "description": "and PLEASE remove the archway standing at the side. It is either an archweay in the WALL to the south as the doorway or it is gone",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 37342,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 48.9,
      "looking_down_degrees": 76.5,
      "position": [
        4857.36,
        37.19,
        514.8
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "4045e5125adc3b7097d9ca5fc4f8dcbc",
  "rooms": [
    {
      "authored": {
        "centre": [
          330,
          -67
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          330,
          -67,
          0
        ]
      },
      "key": "mume:14284122",
      "map_id": "5621",
      "mmapper_cell": [
        330,
        -67,
        0
      ],
      "name": "Dark Hallway"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-11T12:22:03.128Z"
  }
}
```

## What the picture shows

**View:** The camera looks northeast (heading 48.9°) from high above, tilted about 76° down, so the floor reads almost top-down. The crosshair sits near the centre of Dark Hallway (map id 5621), the viewed and current room. Screen-up is roughly northeast, so north is upper-left, east is upper-right, south is lower-right and west is lower-left.

**What is drawn:**
- **Ground:** A pale grey-tan flagstone floor fills the centre. Darker grey cobbles fill the lower-left corner.
- **Walls and edges:** Broad brown earth or rock masses fill the upper-left and upper-right corners. Light stone ledges run along the lower-left and lower-right edges. A low brick wall stands in the upper-centre, and a short brick wall stands at the left edge.
- **Opening:** On the upper-right (east-facing) side there is a gap in the stone wall, shown as a grey checkered floor between two pale stone wall pieces. It sits beside a dark green water channel. This is the most likely "archway at the side".
- **Water:** A dark green channel runs diagonally across the upper-right.
- **Props:** A small brown block sits near the lower-right, and small dark objects (possibly barrels or debris) appear at the bottom-right edge.
- **Labels:** Yellow letters W (upper-left of centre), D (right of centre), A (below centre) and S (lower-right) are drawn on the ground. They are probably exit markers, but I cannot confirm what they mean.

**What looks wrong against the request:**
- The request asks for the archway in the south wall to be removed, or for it to be gone already. The visible archway is on the upper-right side, which is east by my calculation, not south. The lower-right (south) edge shows a plain ledge with no clear arch. The request's wording suggests the user may be pointing at the east opening rather than a south doorway.
- The W label sits upper-left, which does not match west (lower-left) for this heading. This may be a label offset, but it is unverified.

**Also seen:** The gap in the east wall looks like a missing wall section where grey checker tiles replace stone. There may also be a disconnected brick segment at the upper-centre.

**Likely target:** The east-side opening in Dark Hallway (5621). I am moderately sure (about 60%). I cannot verify the south wall from this view alone, and only one room was captured.

_Read at intake on 2026-12-11 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1438.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Acceptance 2026-12-17: broken

The user's words (tools/accept.py, 2026-12-17-2231-4.json):

> Still where it wass

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.1255 covers it; this place is in its note of 2026-12-21.

## Session 2026-12-23

Already met in the data of 2026-12-23, not seen in a picture. 5621's south way has a kit wall with the arch in it (FIX.1255, landed 2026-12-19, after the 'Still where it wass' of 2026-12-17). The east arch that stood free in a strip (24d2ebd8d5) now sits in one full wall shared with 5620, whose words state that arch. No code or data change. Views: mapedit1438-south:5621:side:south, mapedit1438-east:5621:side:east, mapedit1438-top:5621:orbit:49:76:24, mapedit1438-eyes:5621:eyes:180

## Status 2026-12-23

Worked on today, see the outcome noted above. Owed: a picture after the next bake.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
