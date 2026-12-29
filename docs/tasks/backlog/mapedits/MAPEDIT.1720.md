---
id: "MAPEDIT.1720"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "000daaf2e1d759eb1894044cfa954e9f"
requested_at: "2026-12-29T01:03:01Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "MAPEDIT.1590"
---

# MAPEDIT.1720 — there is states that the river is below though and the gate is below. THis must be a section ofthe w

## Request and captured context

```json
{
  "context": {
    "current_room": "11573",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11573"
  },
  "created_at": "2026-12-29T01:03:01Z",
  "description": "there is states that the river is below though and the gate is below. THis must be a section ofthe wall?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 226272,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 16.8,
      "looking_down_degrees": 51.3,
      "position": [
        3045.1,
        47.76,
        2548.12
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "000daaf2e1d759eb1894044cfa954e9f",
  "rooms": [
    {
      "authored": {
        "centre": [
          217,
          -192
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
          217,
          -192,
          0
        ]
      },
      "key": "mume:7119690",
      "map_id": "11573",
      "mmapper_cell": [
        222,
        -198,
        0
      ],
      "name": "Back Alley"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T01:03:07.759Z"
  }
}
```

## What the picture shows

**View:** The camera looks north-northeast (heading 16.8°) from high above, tilted about 51° down, with a 40° field of view. The player is in Back Alley (map id 11573), which is the viewed and current room. The room's exits are west and down.

**What is drawn:**
- **Centre, far:** a large hipped roof of dark brown tiles over a grey-brown building. Its lower edge meets a pale stone wall.
- **Centre, near:** pale flagstone and cobbles in front of the building, with a low stone step or wall band.
- **Lower centre:** a dark wooden plank surface labelled "Bridge (model:mud_boardwalk), running north-south." It crosses a narrow strip of teal water.
- **Lower centre-right:** a light grey stone block or pillar beside the bridge end.
- **Right (east):** a wide teal river with green bushes along its bank, lying lower than the stone ground.
- **Left (west):** a brown plank walkway running north-south, a stone building with small windows, and cobbled ground.
- **Upper right:** a pale stone wall running along the building's east side.

**What looks wrong against the request:**
- The request says the gate is below and that this must be a section of the wall. The picture does not show a gate. The piece labelled as a bridge is a wooden boardwalk, not a wall section. The room text also says the Back Alley's stone stairs descend toward the river, which fits "below" better than a gate.
- The stone block beside the bridge end may be what the request means by a wall piece, but this is a guess.

**Also seen:** the water and bridge sit at a different height from the alley's flagstones, and the stone steps are not clearly drawn. Neither is conclusive from the image.

**Likely target:** Back Alley (11573), specifically the descent to the river and the bridge end at its south-western edge. Confidence is moderate for the room and low-to-moderate for the exact piece, since the request's wording and the picture disagree.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1720.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by MAPEDIT.1590

The same report of the user, already built there and handed over for the bake of 29 December
