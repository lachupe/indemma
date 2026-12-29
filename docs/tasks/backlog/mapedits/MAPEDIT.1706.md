---
id: "MAPEDIT.1706"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e0bdb73e4dd2807844e528144244ba40"
requested_at: "2026-12-29T00:47:07Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "MAPEDIT.1591"
---

# MAPEDIT.1706 — this room could take all space to the north too

## Request and captured context

```json
{
  "context": {
    "current_room": "11537",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11537"
  },
  "created_at": "2026-12-29T00:47:07Z",
  "description": "this room could take all space to the north too",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 239046,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 21.8,
      "looking_down_degrees": 59.6,
      "position": [
        2996.75,
        38.62,
        2488.67
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "e0bdb73e4dd2807844e528144244ba40",
  "rooms": [
    {
      "authored": {
        "centre": [
          214,
          -189.25
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          214,
          -189,
          0
        ]
      },
      "key": "mume:13998700",
      "map_id": "11537",
      "mmapper_cell": [
        214,
        -189,
        0
      ],
      "name": "The Grocery"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:47:14.300Z"
  }
}
```

## What the picture shows

**1. View:** The camera is high and steep, looking down at about 60 degrees. It faces roughly north, turned about 22 degrees toward the east. The player stands in The Grocery (map id 11537), at the centre of the viewed room, which the bottom-centre marker suggests.

**2. What is drawn:**
- **Viewed room:** a small rectangular room with a grey cobbled floor and pale plaster walls under dark brown roof or top trim. The room is enclosed on all sides in the picture.
- **North (far) wall:** a wall with a window of blue-framed panes, set high. Beyond it lies open olive-green ground and a pale stone wall further north at the top left.
- **Inside, north-west:** a grey table or counter with small items on it.
- **West (left):** a brown wooden crate near the wall.
- **East (right):** a dark grey-green cabinet or bench against the wall, and a dark round object near the north-east corner.
- **South (near):** the wall with a second window at lower right. The wall's exact openings are hard to make out.
- **Outside, east:** a label reading "Refuse Mound" and a second building with a window.
- **Figures:** none clearly visible apart from the player marker.

**3. What looks wrong against the request:** The request says the room could take all space to the north. In the picture the north wall is a solid, fully drawn boundary: the room's footprint ends at the window wall, and the olive ground beyond it is outside the room. That matches the request, so the room footprint does not yet extend north.
- Also seen: the north wall appears to have no door, while the room's exits are listed as south and west. The west opening is not clearly visible.
- Also seen: the room's ceiling-level edges and the dark roof trim look thick; I cannot confirm any floating or sunken pieces.

**4. Likely target:** The Grocery (11537), most likely its north wall and the olive ground beyond it. Confidence: moderate. The picture clearly shows open ground north of the room, but I cannot be certain which pieces the worker should change.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1706.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by MAPEDIT.1591

The same report of the user, already built there and handed over for the bake of 29 December
