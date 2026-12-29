---
id: "MAPEDIT.1716"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "de67531218393d0a49ab023e87026688"
requested_at: "2026-12-29T00:54:57Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "MAPEDIT.1589"
---

# MAPEDIT.1716 — This is also A NARROW LANE. The description also suggests there is a building west, towards the stre

## Request and captured context

```json
{
  "context": {
    "current_room": "11578",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11578"
  },
  "created_at": "2026-12-29T00:54:57Z",
  "description": "This is also A NARROW LANE. The description also suggests there is a building  west, towards the street",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 301742,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 351.6,
      "looking_down_degrees": 37.2,
      "position": [
        3014.09,
        41.26,
        2532.78
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "de67531218393d0a49ab023e87026688",
  "rooms": [
    {
      "authored": {
        "centre": [
          214,
          -190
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
          214,
          -190,
          0
        ]
      },
      "key": "mume:7308041",
      "map_id": "11578",
      "mmapper_cell": [
        219,
        -198,
        0
      ],
      "name": "Chapman's Lane"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:55:04.080Z"
  }
}
```

## What the picture shows

**View:** The camera is at about (3014, 41, 2533) in the tharbad space, looking north (heading 351.6°, slightly west of north) and tilted down about 37°, with a 40° field of view. The viewed room is Chapman's Lane (map id 11578), which is also the current room. The player marker is the small glyph on the ground near the image centre.

**What is drawn:**
- **North (far, centre-top):** a large grey stone gatehouse with an arched gate and crenellated wall running left and right.
- **West (left, nearer):** a two-storey stone building with a steep terracotta-red tiled roof, dark wood window frames and a grey-blue stone front. Its gable faces the lane.
- **Centre:** a smaller stone building with a grey slate roof, a dark wooden double door, four windows and a small sign. A stone wall with a gap sits in front of it, and rubble or boulders lie at its corner.
- **South/foreground:** low stone wall segments enclose a cobbled courtyard with sandy patches.
- **East (right):** a large light stone building with several windows, and dark barrel-like props on a flat roof.
- **Ground:** grey-brown cobblestones throughout.
- **Minimap (top right):** the current room is marked, with a label reading "a building" nearby.

**What looks wrong against the request:**
- The request says a building lies west, towards the street. The red-roofed building is on the left, so its position roughly fits. Its exact placement relative to this room's west side is hard to confirm from the image alone.
- The request says this is a narrow lane. The space between the buildings looks wide and open, with a courtyard-like area, not a narrow passage. This is the main mismatch.
- The room text (north, east, south, up exits) implies the lane runs between two buildings. The picture shows a walled open area instead.

**Also seen:** the chat box at the bottom reads "gests there is a building west, towards the street". Part of the text is cut off. Several mapedit ticket lines are queued in the log.

**Likely target:** Chapman's Lane (11578). I'm fairly confident (about 80%) this is the room the request concerns. The west building is the piece most likely meant, though I'm less sure (about 60%) that the request is about its placement rather than the lane's width.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1716.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by MAPEDIT.1589

The same report of the user, already built there and handed over for the bake of 29 December
