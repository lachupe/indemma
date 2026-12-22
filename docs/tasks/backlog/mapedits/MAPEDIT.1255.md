---
id: "MAPEDIT.1255"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9d295eb4d9b56d67ff4f24c0c939720d"
requested_at: "2026-11-28T00:19:03Z"
closed: "2026-12-02"
---

# MAPEDIT.1255 — i thought the fix already landed? exit north leads to a miniature room, which stands on a greed pad.

## Request and captured context

```json
{
  "context": {
    "current_room": "15922",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "15922"
  },
  "created_at": "2026-11-28T00:19:03Z",
  "description": "i thought the fix already landed? exit north leads to a miniature room, which stands on a greed pad. I also think the scaling is broken in this case. The house could be bigger, even as a miniature, there is space, it looks smaller then a dwarf!",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 205806,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 2.4,
      "looking_down_degrees": 45.5,
      "position": [
        5391.29,
        24.21,
        1073.37
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "9d295eb4d9b56d67ff4f24c0c939720d",
  "rooms": [
    {
      "authored": {
        "centre": [
          363,
          -101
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
          363,
          -101,
          1.4453125
        ]
      },
      "key": "mume:13450600",
      "map_id": "15922",
      "mmapper_cell": [
        363,
        -101,
        0
      ],
      "name": "Overgrown Fields"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T00:19:11.533Z"
  }
}
```

## What the picture shows

**View:** The camera stands south of the room and looks north, with its heading at about 2° (almost due north) and tilted about 45° down. The player (small brown figure with a cyan ring) stands near the bottom centre of the picture, so the viewed room is Overgrown Fields (15922), and the player is inside it.

**What is drawn:**
- **Ground:** Pale sandy-beige floor fills most of the room. Grass and reeds surround it outside the walls.
- **Green pad:** A flat, olive-green translucent slab covers the north-centre of the room, starting just ahead of the player and reaching the far edge. Its front edge is jagged, not cleanly squared.
- **Miniature house:** On the far side of the green pad, north-centre, stands a small weathered timber shack with dark grey-brown frame and a doorway at its base. It sits on the pad, not on the sand.
- **Walls:** Rounded grey stone walls run along the west (left) side, north-south, and along the south (near) side, east-west. The south wall has a dark gap near the bottom centre-right, where it looks open.
- **Props:** Dark mounds of rubble or bushes lie scattered on the sand, mostly west and south. A broken grey stone pillar and a cylinder (barrel-like) sit at the east (right) edge. A dark wreck or log lies in the grass beyond the north-east corner.
- **Trees:** Large dark-green trees and conifers stand at the north-west, outside the room.

**What looks wrong against the request:**
- The house on the green pad is the miniature the request describes. In the picture it is about 3 player-heights tall at its far position. It is hard to judge scale from a single view, so this is a guess. Its base is roughly 3 player-widths wide. The request says it looks smaller than a dwarf. The picture suggests it may look small, but it is not clearly smaller than the player. Treat the scale claim as uncertain.
- The green pad is the "greed pad" in the request, probably a typo for "green". It looks like a flat overlay that sits over the sand.

**Also seen:** The south wall gap near bottom centre-right may be a visual opening, not a true exit. Dark shadow blocks sit at the gap.

**Rooms:** The request's north exit leads to a room that is not in the captured list, so I cannot name it. The most likely subject is Overgrown Fields (15922), since it is the viewed room with the green pad and miniature house. Confidence is moderate, about 70%.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1255.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
