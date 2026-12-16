---
id: "MAPEDIT.1381"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "39329a2247a5f48438d5cf02810df37d"
requested_at: "2026-12-08T21:14:16Z"
landed: "62ba87491e16 2026-12-09"
asked_user: "2026-12-16 62ba87491e16 5b2b89563e2b7a8f the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.1381 — broken ladder, souther room has exit up. it draws a ladder going all the way north, then up, then so

## Request and captured context

```json
{
  "context": {
    "current_room": "5591",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5591"
  },
  "created_at": "2026-12-08T21:14:16Z",
  "description": "broken ladder, souther room has exit up. it draws a ladder going all the way north, then up, then somewhere outside. I'd like to fix this as the rootcase, to not draw some broken ladders, but an easy way to fix is to move this whole lower rooms to a proper placement, to be closer to the upper rooms",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 36454,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 327.7,
      "looking_down_degrees": 28.4,
      "position": [
        4726.95,
        19.32,
        615.35
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "39329a2247a5f48438d5cf02810df37d",
  "rooms": [
    {
      "authored": {
        "centre": [
          320,
          -71
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          320,
          -71,
          -1
        ]
      },
      "key": "mume:14384935",
      "map_id": "5591",
      "mmapper_cell": [
        320,
        -70,
        0
      ],
      "name": "Storage Room"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T21:14:27.434Z"
  }
}
```

## What the picture shows

**View**

The camera stands above and south-east of the room, looking north-north-west (heading 327.7°) and tilted down about 28°. The viewed room is the Storage Room (map id 5591), which is also the current room. The player figure stands near the centre of the floor, marked by a cyan ring.

**What is drawn**

- **Floor:** a cobblestone-like tile floor in brown-grey, lit only in a small pool around the figure. The outer parts fade into darkness.
- **Walls:** pale cream wall slabs enclose the room along the far (north/north-west) side and the right (east) side. The near (south) and left (west) edges are dark and mostly unlit. Several vertical dark gaps or posts break the wall line, possibly openings or seams.
- **Ladder-like object:** at the far top-right, near the north-east corner, a dark slatted shape runs diagonally from the wall top outward into the air and ends in empty space. It looks like the ladder from the request, drawn past the wall rather than against it.
- **Up marker:** a small glowing up-arrow sits on the floor at the lower-centre of the view (south side of the room). It stands for the room's up exit.
- **Props:** a few low grey mounds or stones lie on the floor near the centre-right.
- **Other:** a dashed white outline marks the room's floor edge at the bottom-left and bottom-right. A small stub sits on the north-east wall.

**What looks wrong against the request**

- **Ladder** (north-east, beyond the north wall): it is drawn past the wall and ends in the air, matching the request's "broken ladder going north, then up, then outside". The request's fix is to move the lower rooms, not to repair the ladder in place.
- **Up arrow** (floor, south-centre): this marks the up exit, which the request says the southern room has. The arrow sits on the floor with no visible ladder or opening beneath it.

**Also seen:**
- A pale grey slab floats far to the right, outside the room.
- Dark gaps or posts in the north wall line.
- Dashed boundary lines at the floor edge.

**Likely target**

The Storage Room (5591) is most likely the room the request means, since it is the viewed room and it has the up marker. Confidence is moderate: the request says "southern room", and only this room was captured, so I cannot check its position relative to the rooms above.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1381.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
