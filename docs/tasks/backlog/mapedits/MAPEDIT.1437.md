---
id: "MAPEDIT.1437"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0be780191388b292bb378b0ed74a7b25"
requested_at: "2026-12-11T12:21:31Z"
landed: "24d2ebd8d58d 2026-12-12"
asked_user: "2026-12-16 24d2ebd8d58d c587e332c516ea7f the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.1437 — if we make this room smaller, there is no need to leave the gap to the room to the east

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
  "created_at": "2026-12-11T12:21:31Z",
  "description": "if we make this room smaller, there is no need to leave the gap to the room to the east",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 37610,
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
  "request_id": "0be780191388b292bb378b0ed74a7b25",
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
    "received_at": "2026-12-11T12:21:37.631Z"
  }
}
```

## What the picture shows

**View:** The camera looks down steeply (about 76° below horizontal) from high above, heading about 49°, so north is toward the upper-left of the picture and east is toward the lower-right. The viewed room is 5621, Dark Hallway. The cyan ring near the centre marks the player's position.

**What is drawn:**
- **Floor of the viewed room:** Pale grey-tan flagstone in the middle, with a dark stone-tile area to the lower-left and lower-centre.
- **Walls:** Low tan-brick walls run along the upper-left edge and cut across the upper-middle. A pale limestone-capped wall runs along the lower-left edge. A tan brick wall runs diagonally across the lower-right, bordering the floor.
- **Water:** A dark green-grey channel runs diagonally from the top-centre to the right edge, passing east of the room.
- **Crossing:** A grey cobbled strip with pale kerbs crosses the water at the upper-right, like a bridge or ramp.
- **Big brown masses:** Large flat brown slabs fill the top-left and top-right, probably the terrain or buildings beyond the room.
- **Props:** A dark brown block sits near the centre-right, and small dark objects are at the lower-right corner.
- **Labels:** Yellow letters W (upper-left), D (centre-right), A (lower-centre) and S (lower-right). They appear to be exit markers, but which exit each one stands for is a guess.

**What looks wrong against the request:** The request asks to shrink this room so the gap to the room to the east disappears. In the picture, the east side of the floor (past the D and S labels) runs out to the tan brick wall and the water edge with an open strip of ground between them. That strip is the gap the request means. The dark brown block near the centre-right looks like a prop or a sunken piece rather than floor.

**Also seen:** The brown masses at the top are not cleanly tied to the floor, and the wall pieces at the upper-left look broken or overlapping. The lower-right corner has small scattered objects.

**Likely target:** Room 5621, Dark Hallway (the only captured room). I am fairly sure of this, since it is the viewed room. The eastern neighbour is not in the context, so I cannot name its id.

_Read at intake on 2026-12-11 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1437.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Decision 2026-12-11 (mapedit-decide-1211)

The user, 2026-12-11: 'send this over comms to meshy session'. Posted on the laptop channel (with twin MAPEDIT.1438) for the meshy session to take; stays open.
