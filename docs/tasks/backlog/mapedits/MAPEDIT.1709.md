---
id: "MAPEDIT.1709"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "68c1ac3b5c91efda93e10257aa57b548"
requested_at: "2026-12-29T00:49:46Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "MAPEDIT.1589"
---

# MAPEDIT.1709 — place some block to the north? block the exit

## Request and captured context

```json
{
  "context": {
    "current_room": "11576",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11576"
  },
  "created_at": "2026-12-29T00:49:46Z",
  "description": "place some block to the north? block the exit",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 199354,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 3.4,
      "looking_down_degrees": 24.9,
      "position": [
        3022.86,
        4.96,
        2515.04
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "68c1ac3b5c91efda93e10257aa57b548",
  "rooms": [
    {
      "authored": {
        "centre": [
          215,
          -191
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
          -191,
          -1
        ]
      },
      "key": "mume:525943",
      "map_id": "11576",
      "mmapper_cell": [
        220,
        -199,
        0
      ],
      "name": "A Landing"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:49:53.347Z"
  }
}
```

## What the picture shows

**View:** The camera stands at roughly 3 metres height, looking north (heading 3.4°, slightly east of north) and tilted about 25° down. The viewed room is A Landing (map id 11576). The player's figure stands in the room's middle, so the view is looking north from inside it.

**What is drawn:**
- **Ground:** Light tan wooden planks in alternating stripes cover the centre and near field, as a dock or pier would. Dark brown round mooring posts (bollards) stand around the edge, a few near the far side and two near the camera.
- **North (ahead, far):** Planks continue to the horizon with no wall, block or doorway across them. Pale green grass patches and a dull tan field lie beyond. A thin reddish-brown line runs across the middle distance, probably a rope or rail.
- **West (left):** A tall crenellated grey stone wall with merlons runs across the left edge.
- **East (right):** A tall, square grey stone pillar or wall block stands on the right, with grey cobblestone paving beyond it. A dark rounded object (cart or bundle) sits near the right edge.
- **Figure:** A small hooded, brown-cloaked character stands on a cyan selection ring in the centre.
- **Labels:** A tooltip reads "Bridge (pier)" to the right of centre. The lower-left shows a scrolling chat log of "#createticket mapedit request" lines. The bottom input reads "bug report: place some block to the north? block the exit".

**What looks wrong against the request:**
- The request asks to block the exit to the north, but A Landing lists exits east, south and west only. No north exit is drawn or listed. The room description mentions the Thirsty Rangers' Inn to the north, which is not an exit.
- The north side of the room is open planking with no block, so the requested block is missing there.

**Also seen:** The planks and stone walls read as separate pieces with no clear join. The "Bridge (pier)" tooltip and chat log are UI overlays, not map geometry.

**Likely target:** A Landing, map id 11576 (high confidence, it is the viewed and current room). The request most likely means a blocking wall or obstacle on the north edge, though it is unclear whether the player wants a north exit added or just a block placed.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1709.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by MAPEDIT.1589

The same report of the user, already built there and handed over for the bake of 29 December
