---
id: "MAPEDIT.1432"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "72df291a6cec94e7c07e89dbc150e44e"
requested_at: "2026-12-11T12:18:43Z"
landed: "b9f1482552ae 2026-12-12"
asked_user: "2026-12-16 b9f1482552ae 41a8e5df377211e8 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.1432 — What is it with the exit west? WHy is there no opening or something?

## Request and captured context

```json
{
  "context": {
    "current_room": "5606",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5606"
  },
  "created_at": "2026-12-11T12:18:43Z",
  "description": "What is it with the exit west? WHy is there no opening or something?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 58058,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 267.7,
      "looking_down_degrees": -7.7,
      "position": [
        4787,
        -8.06,
        512
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "72df291a6cec94e7c07e89dbc150e44e",
  "rooms": [
    {
      "authored": {
        "centre": [
          325,
          -67
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          1,
          1
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          325,
          -67,
          -2
        ]
      },
      "key": "mume:2114878",
      "map_id": "5606",
      "mmapper_cell": [
        328,
        -71,
        0
      ],
      "name": "Large Chamber"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-11T12:18:50.122Z"
  }
}
```

## What the picture shows

**View:** The camera stands inside the viewed room, Large Chamber (map id 5606), at heading 267.7°, which is almost exactly west. It looks slightly downward (-7.7°) with a 72° field of view, at about eye height in the room.

**What is drawn:**
- **Ahead (west):** a solid rock wall face filling the centre of the view. It has no doorway, arch, gap, door or opening.
- **Left and right (south and north):** rough, dark brown rock walls that run toward the viewer and meet the far wall in a corner.
- **Ceiling:** dark, rough rock curving over the top of the view.
- **Floor:** flat, grey-brown stone, uneven in texture but with no steps, holes, water or props.
- **Props, figures and labels:** none visible. The lighting is dim throughout.

**What looks wrong against the request:** The request says the west exit has no opening. The picture agrees: the west wall of Large Chamber, directly ahead, is closed rock with no opening at all. If the map records a west exit from 5606, the wall should show a passage or doorway there, so the missing opening is the likely problem. This is a guess, because the context does not list the room's exits.

**Also seen:** Nothing else looks broken. There are no gaps, floating pieces or overlapping walls in this view.

**Likely target:** Large Chamber, map id 5606 (the viewed and current room). I am fairly sure of this, since the camera is inside it and faces the west wall. I am less sure whether the exit is genuinely meant to exist, because the picture alone cannot show the map's exit data.

_Read at intake on 2026-12-11 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1432.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
