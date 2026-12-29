---
id: "MAPEDIT.1721"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1d181d1dcf0dcebb25751248cc03a4b6"
requested_at: "2026-12-29T01:04:18Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "MAPEDIT.1630"
---

# MAPEDIT.1721 — i guess the building above is not built this way. It is indeed on the bank of the river

## Request and captured context

```json
{
  "context": {
    "current_room": "11593",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11593"
  },
  "created_at": "2026-12-29T01:04:18Z",
  "description": "i guess the building above is not built this way. It is indeed on the bank of the river",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 280270,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 342.8,
      "looking_down_degrees": 47.3,
      "position": [
        3039.09,
        40.4,
        2551.1
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "1d181d1dcf0dcebb25751248cc03a4b6",
  "rooms": [
    {
      "authored": {
        "centre": [
          215,
          -192
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          215,
          -192,
          -1
        ]
      },
      "key": "mume:3212914",
      "map_id": "11593",
      "mmapper_cell": [
        220,
        -200,
        0
      ],
      "name": "The Greyflood"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T01:04:24.179Z"
  }
}
```

## What the picture shows

**View:** The camera looks north, slightly west (heading about 343°), tilted about 47° down from a high position. The player's room is The Greyflood (map id 11593), which is also the viewed room. Its exits are north, east and west.

**What is drawn:**
- **Near (south) and centre:** A pale, translucent white-grey box hangs over a open ground area. Inside it sit several low wooden fence or railing segments on straw-strewn ground, plus a wooden door-like panel at the lower-left edge.
- **Left (west):** Teal river water with a stone bridge arch at the far left edge, and a low wooden-shuttered building with a dark roof across the water.
- **Right (east):** Teal water channel, a long wooden boardwalk or pier running north-south, and grey cobbled paving with a stone wall.
- **Far (north), top:** A tall three-storey stone building with brown-framed windows, set behind a stone parapet wall with shrubs. Its base sits on a pale stone terrace.
- **Bottom-right:** Another stone building with a dark tiled roof.
- **Overlay:** A minimap at top right, and a bug-report input box.

**What looks wrong against the request:**
- The request says the building above should be on the bank of the river. In the picture, the tall stone building at the top is separated from the water by a pale terrace, a stone wall and paved ground, so it does not appear to touch the river. It should sit directly on the bank, as the room description says ("built right up to the bank of the Greyflood").
- **Also seen:** The translucent white box over the central ground looks like a floating selection or highlight slab. Dark brown exit-style marks and a wooden door panel float at ground level. The fence segments look like they sit on straw without a clear floor.

**Likely target:** The Greyflood (11593), specifically the tall stone building to the north and its base or terrace. Confidence is moderate (about 70%): the building placement is clear, but the exact pieces the report means are a guess.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1721.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by MAPEDIT.1630

The same report of the user, already built there and handed over for the bake of 29 December
