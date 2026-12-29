---
id: "MAPEDIT.1733"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "605de602ba55b452db4ce04b846928ac"
requested_at: "2026-12-29T01:10:50Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "FIX.2252"
---

# MAPEDIT.1733 — the cave is broken

## Request and captured context

```json
{
  "context": {
    "current_room": "4020",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "4020"
  },
  "created_at": "2026-12-29T01:10:50Z",
  "description": "the cave is broken",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 144676,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 84,
      "looking_down_degrees": 23.3,
      "position": [
        2985.85,
        16.53,
        -383.67
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "605de602ba55b452db4ce04b846928ac",
  "rooms": [
    {
      "authored": {
        "centre": [
          214,
          -11
        ],
        "frame": "space:fornost-erain",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          214,
          -11,
          1
        ]
      },
      "key": "mume:10465586",
      "map_id": "4020",
      "mmapper_cell": [
        214,
        -11,
        0
      ],
      "name": "A Low, Damp Tunnel"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T01:10:56.498Z"
  }
}
```

## What the picture shows

**View**
The camera looks east (heading 84°, nearly due east) from a high vantage, tilted about 23° downward. The viewed room is #4020, "A Low, Damp Tunnel", which is the current room. The player is in this room.

**What is drawn**
- **Ground:** A large expanse of dark brown, rocky, uneven stone fills most of the frame, sloping down toward the bottom and left. It reads as a single rock mass, not as tiled floor.
- **Centre-left:** A shallow, dark hollow or pit in the rock. A small warm light, possibly a torch or lamp, sits near it.
- **Teal ring:** A glowing teal ring lies on the ground near the centre-left, probably the viewed-room marker.
- **Centre-right:** A tall, thin stone spike or stalagmite rises from the rock.
- **Walls:** No clear enclosing walls, doors or openings are visible. The tunnel's walls are not readable in this view.
- **Lower right:** A dark, flat-topped shelf or ledge extends toward the edge of the frame.
- **Overlay:** A dialog box reading "the cave is broken" sits in the middle, and a chat log and minimap are at the edges.

**What looks wrong against the request**
- The request says the cave is broken. The rock mass looks continuous and unbounded, with no visible tunnel walls, so the room's enclosure seems to be missing. This is the most likely break.
- The room's text says the tunnel has exits west and down. No stairs, downward opening or west opening is visible in the picture.
- **Also seen:** The rock mass appears to extend beyond the room's tile, and the hollow may be a sunken piece. The flat ledge at the lower right may be a grey slab or floating piece. These are guesses from the image.

**Likely target**
- Room #4020 "A Low, Damp Tunnel" (mmapper cell 214, -11, 0). Confidence is moderate for the room, since the viewed room is clearly #4020. Confidence is low for the exact defect, since the walls and exits are not clearly visible.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1733.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by FIX.2252

The same report of the user, already built there and handed over for the bake of 29 December
