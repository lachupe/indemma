---
id: "MAPEDIT.1441"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8df1d253a109bcaee5cb7d035923f4b3"
requested_at: "2026-12-10T23:36:41Z"
landed: "afd7c1552293 2026-12-13"
asked_user: "2026-12-16 afd7c1552293 4ec7484e9903d6d9 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.1441 — holding torch in a very wrong way

## Request and captured context

```json
{
  "context": {
    "current_room": "119803",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119803"
  },
  "created_at": "2026-12-10T23:36:41Z",
  "description": "holding torch in a very wrong way",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 57048,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 192.4,
      "looking_down_degrees": 27.5,
      "position": [
        3122.09,
        5.77,
        -438.52
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "8df1d253a109bcaee5cb7d035923f4b3",
  "rooms": [
    {
      "authored": {
        "centre": [
          221,
          -8
        ],
        "frame": "space:fornost-erain",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          221,
          -8,
          0
        ]
      },
      "key": "mume:7690034",
      "map_id": "119803",
      "mmapper_cell": [
        221,
        -8,
        0
      ],
      "name": "Market Square"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-11T11:43:14.338Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks roughly south (heading 192.4°, slightly west of south) and tilts down about 27.5°, at a height of about 5.8. The player stands in the viewed room, Market Square (map id 119803), which is also the current room. A cyan ring under the player marks the selection.

**2. What is drawn:**
- **Player (centre):** A figure in a dark hooded cloak and tunic. A small orange flame glows at the figure's right side (viewer's right), at about waist height, pressed against the robe rather than held out in the open.
- **Ground:** Large grey-tan flagstones with dark seams, lit warmly in the middle and darker toward the edges. Shadows fall across them.
- **Back-left wall:** A tall whitewashed stone-block wall running across the back, under a dark tiled roof overhang at the top of the frame.
- **Crates:** A wooden crate or cart with dark side straps sits left of the player, against the wall. A larger open wooden crate sits right of the player.
- **Right-back:** A wooden well frame with a crossbeam and a small roof, beside a stone building corner. A small dark bench or chair stands near it.
- **Figures:** A NPC labelled "Scholar" stands lower left, in a brown vest and white shirt, with a white ring at its feet. A faint figure appears at the top right edge.

**3. What looks wrong against the request:**
- The torch, which is the subject of the request ("holding torch in a very wrong way"), is not in the player's hand as a visible grip. Its flame is stuck to the body's right flank at hip level, angled up along the cloak, so the arm and hand are not visibly holding it. It should be held in the hand, out to the side or raised, if the request means a normal grip. This is a guess from one frame.
- Also seen: the torch appears partly sunk into the cloak, and the player's hand is hidden, so the attachment point is unclear.
- Also seen: the Scholar's white selection ring sits on the floor at the picture edge, which may be a separate indicator and not a fault.

**4. Likely target:** The request most likely points at the player's torch in the Market Square room (119803). Confidence in the room is high, since it is the only captured room and the viewed room. Confidence that the problem is the torch grip is moderate: it is the only item the request names, and the flame's position against the body is the clearest anomaly in the image.

_Read at intake on 2026-12-11 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1441.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
