---
id: "MAPEDIT.1714"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "11895a6dc8bf3b50b3ea5513ab4ebd7e"
requested_at: "2026-12-29T00:52:40Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "MAPEDIT.1593"
---

# MAPEDIT.1714 — the river to the west and south is missing

## Request and captured context

```json
{
  "context": {
    "current_room": "119659",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119659"
  },
  "created_at": "2026-12-29T00:52:40Z",
  "description": "the river to the west and south is missing",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 203050,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0.4,
      "looking_down_degrees": 37.5,
      "position": [
        2927.46,
        62.92,
        2609
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "11895a6dc8bf3b50b3ea5513ab4ebd7e",
  "rooms": [
    {
      "authored": {
        "centre": [
          209,
          -193
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          209,
          -193,
          0
        ]
      },
      "key": "mume:13375",
      "map_id": "119659",
      "mmapper_cell": [
        208,
        -193,
        0
      ],
      "name": "On the Docks"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:52:46.666Z"
  }
}
```

## What the picture shows

**View:** The camera stands high above the town, about 63 units up, pitched down 37.5° and looking north (heading 0.4°, FOV 40). The viewed and current room is On the Docks (map id 119659, key mume:13375). The player is most likely standing there, since the room text describes the docks and water below the planks.

**What is drawn:**
- **West (left of view):** Wide, flat ground in sandy brown with patches of green grass. No water, no drop, and no riverbank edge is visible.
- **North/centre:** A walled stone-paved yard with a grey-roofed building and a red-tiled roof building at the upper right. A stone wall with a tower runs along the left edge of the yard.
- **South (bottom centre):** A lighter stone stairway or ramp descends toward the south, ending in a grey-roofed house. No water is visible at its foot.
- **Right-centre:** A small teal strip between buildings, about 200 pixels wide, which may be a small water channel.
- **Labels:** A tooltip reads "south: The Greyflood, 1 storey down", drawn in the 3D view. A bug-report box is open at the bottom centre.

**What looks wrong against the request:** The request says the river to the west and south is missing. In the picture, the west side is bare grass and dirt, and the south side ends in stairs and a house with no water. The room description says waves break against the riverbank below the planks, but no water appears on the west or south sides of the docks.

**Also seen:** The teal strip at right-centre is the only water visible and is too small to be the river. The minimap shows a blue highlighted strip at the bottom right, which may mark the unrendered river area.

**Likely target:** On the Docks (119659) is the most likely target, since it is the viewed room and the request concerns its missing neighbours. Confidence is high for the room and moderate for the claim that the missing river lies to its west and south. The Greyflood to the south is named only in the tooltip, not among the captured rooms.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1714.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by MAPEDIT.1593

The same report of the user, already built there and handed over for the bake of 29 December
