---
id: "MAPEDIT.1284"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0ff81f2b058654e1b68e879ec9bdbfde"
requested_at: "2026-11-28T01:01:16Z"
closed: "2026-12-02"
---

# MAPEDIT.1284 — the entrance to the east (on the screen) should be lower, and smaller. Its lower border also does no

## Request and captured context

```json
{
  "context": {
    "current_room": "14565",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "14565"
  },
  "created_at": "2026-11-28T01:01:16Z",
  "description": "the entrance to the east (on the screen) should be lower, and smaller. Its lower border also does not quite fit into the room",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 145704,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 7.1,
      "looking_down_degrees": 10.6,
      "position": [
        5015.16,
        31.15,
        2155.39
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "0ff81f2b058654e1b68e879ec9bdbfde",
  "rooms": [
    {
      "authored": {
        "centre": [
          339,
          -169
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
          339,
          -169,
          5.58763599395752
        ]
      },
      "key": "mume:7000313",
      "map_id": "14565",
      "mmapper_cell": [
        339,
        -169,
        0
      ],
      "name": "Small Hills"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T01:01:23.415Z"
  }
}
```

## What the picture shows

**View:** The camera stands at about (5015, 31, 2155) with a heading of 7.1°, almost due north and slightly east. It looks slightly downward (10.6°) from a low height, with a 40° field of view. The viewed and current room is Small Hills (14565), which is the only captured room, so the scene is probably this room, though that is a guess.

**What is drawn:**
- **Foreground, right of centre (the east entrance on screen):** A grassy mound with an arched opening cut into its slope. Vertical wooden stakes stand in front of the opening, and a dark grey block sits at its lower left. A dirt path runs from the arch toward the viewer and down to the left.
- **Lower right corner:** Several large grey slabs or boulders, partly cut off by the frame.
- **Left foreground:** A large rounded grey boulder and smaller rocks, with tall grass across the ground.
- **Middle distance:** A low grey-block wall running left to right, with a broad tree in front of it, and bushes and rocks along its right end.
- **Far background:** Mountains with snow caps, and a tall conifer at top right. The labels "Rivendell" and "The Misty Mountains" are drawn over the scene.
- **Figure:** A player-like figure stands bottom left, on a cyan ring marker.

**What looks wrong against the request:**
- The arched entrance on the east side (right of centre) sits high on the slope and is large. The request asks for it to be lower and smaller.
- Its lower edge does not sit on the room's ground. The base of the arch and its dark block appear to sink into or stand on the slope rather than fitting the floor of the room.

**Also seen:** The wooden stakes overlap the opening and look like they stand in front of the arch rather than in it. The dark block at the arch base looks like a separate piece, not part of the entrance. The corner slabs at bottom right are cut off by the frame.

**Likely target:** The arched entrance on the right of the view, in Small Hills (14565). I am fairly sure (about 80%) it is this piece, since it is the only feature the request describes, but I cannot tell from the picture alone whether it is a room-level feature or part of the overlay file `data/world_overlay.json`.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1284.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
