---
id: "MAPEDIT.1684"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5f3cb0ef31d07f30354e036b97eff643"
requested_at: "2026-12-29T00:10:51Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "FIX.2247"
---

# MAPEDIT.1684 — the roofs could also open up completelly

## Request and captured context

```json
{
  "context": {
    "current_room": "5704",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5704"
  },
  "created_at": "2026-12-29T00:10:51Z",
  "description": "the roofs could also open up completelly",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 127602,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 343.2,
      "looking_down_degrees": 39.8,
      "position": [
        4890.29,
        76,
        632.25
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "5f3cb0ef31d07f30354e036b97eff643",
  "rooms": [
    {
      "authored": {
        "centre": [
          330,
          -69
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          0.75,
          0.75
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          330,
          -69,
          0
        ]
      },
      "key": "mume:9229105",
      "map_id": "5704",
      "mmapper_cell": [
        325,
        -74,
        0
      ],
      "name": "The Entrance Hall of the Temple"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:10:57.779Z"
  }
}
```

## What the picture shows

**1. View:** The camera is high (height 76) and looks down at about 40 degrees, heading roughly north (343°, slightly west of north). The view centres on The Entrance Hall of the Temple (map id 5704), the current and viewed room. Its exit is south.

**2. What is drawn:**
- **Roof of the hall (centre, large):** a flat, sand-coloured slab covering most of the view, closed with no visible opening. Two low domes sit on it, one left of centre and one right of centre, both the same colour as the slab.
- **Upper left (north-west of the hall):** a rectangular walled recess with stone sides, open to the sky, looking like a sunken courtyard or lower block.
- **Upper right (north-east):** a thin upright post or pillar on the roof's north-east edge.
- **Lower centre (south of the hall):** a small stone-walled building with an open top. Its interior shows brown rubble and debris, with a dark opening on the left side. This is the room south of the hall, reached by the south exit.
- **Ground:** olive-brown grass and dirt, with a blue-grey water or flat patch at the far left.
- **Label:** a tooltip reads "down: Narrow Winding Stair, 1 storey down", pointing to the exit down.

**3. What looks wrong against the request:** The request asks that the roofs could also open up completely. The hall's roof is drawn as a solid, closed slab with no opening or hinge, so it cannot currently show as open. The only open-roofed piece is the south building, which suggests the open-roof look already exists for some rooms.

**Also seen:** the domes on the roof look like unexplained props; the north-west recess and the lower building have walls that do not connect cleanly to the roof slab; the grey-brown roof edges are abrupt.

**4. Likely target:** Room 5704, The Entrance Hall of the Temple, with the roof slab as the piece to change (high confidence). The south building below may serve as the example of an open roof (moderate confidence).

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1684.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by FIX.2247

One cause: what stands between camera and player; the room is named in a note there
