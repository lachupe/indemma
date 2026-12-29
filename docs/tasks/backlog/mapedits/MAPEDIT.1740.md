---
id: "MAPEDIT.1740"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "50524e7d25af7b8969085fee017572e3"
requested_at: "2026-12-29T01:15:21Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "FIX.2247"
---

# MAPEDIT.1740 — new buildings are not transprent though

## Request and captured context

```json
{
  "context": {
    "current_room": "102574",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "102574"
  },
  "created_at": "2026-12-29T01:15:21Z",
  "description": "new buildings are not transprent though",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 303470,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 348.9,
      "looking_down_degrees": 37.8,
      "position": [
        3060.92,
        20.59,
        -454.84
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "50524e7d25af7b8969085fee017572e3",
  "rooms": [
    {
      "authored": {
        "centre": [
          217,
          -5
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
          217,
          -5,
          0
        ]
      },
      "key": "mume:13888254",
      "map_id": "102574",
      "mmapper_cell": [
        217,
        -1,
        0
      ],
      "name": "Guild Street"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T10:26:09.189Z"
  }
}
```

## What the picture shows

**View:** The camera is high, looking down at about 38 degrees, with a heading of about 349 degrees (almost due north, slightly west). It is over Guild Street (map id 102574), the current and viewed room. The view covers the street and the buildings on its sides.

**What is drawn:**
- **Centre, mid-height:** a large grey slate roof slopes diagonally from upper left to lower right. It is opaque and hides the ground and street behind it.
- **Upper left, near:** a wooden beam or awning runs diagonally along the roofline, with a weathered stone wall above it.
- **Upper centre and right, far:** stone walls with wooden-framed windows and a dark door. A stone staircase rises on the right.
- **Right, mid-height:** a stone building with a balcony-like ledge and a stone staircase with dark railings going down toward the street.
- **Lower left, near:** a brick chimney stack on a stone base, with brown cobblestone paving beside it.
- **Ground:** brown cobbles at lower left, pale sand-coloured paving at upper left and middle, and a grey cobbled surface under the roof.
- **Figures, labels in the 3D view:** none visible. Labels appear only on the minimap.

**What looks wrong against the request:** The request says the new buildings are not transparent, meaning they should be see-through like the other buildings. The large slate roof in the centre is fully opaque and blocks the view of the street and whatever lies beneath it. The stone walls on the right also look solid. Those are the likely new buildings (guess).

**Also seen:** The roof edge on the lower right ends in a hard diagonal clip line, and the roof near the top centre overlaps the walls, which may be part of the same rendering problem.

**Likely target:** Guild Street, map id 102574, is the room the request points at. I am fairly sure of this because it is the viewed room. Which building is the new one is uncertain. My guess is the large roofed building that fills the centre of the view.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1740.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by FIX.2247

One cause: what stands between camera and player; the room is named in a note there
