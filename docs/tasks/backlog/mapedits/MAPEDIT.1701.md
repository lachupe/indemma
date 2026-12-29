---
id: "MAPEDIT.1701"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "898ad2e77f18dc1c06720bcc69e44cc7"
requested_at: "2026-12-29T00:44:06Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "MAPEDIT.1588"
---

# MAPEDIT.1701 — the problem here has an easy solution, i guess. Yes, the room is big. But most part of it should be 

## Request and captured context

```json
{
  "context": {
    "current_room": "105212",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "105212"
  },
  "created_at": "2026-12-29T00:44:06Z",
  "description": "the problem here has an easy solution, i guess. Yes, the room is big. But most part of it should be a filler. The whole part to the south. nothern part, where some of the connected rooms are (east) is important. So placement point should be in the north. The whole room should be like in the north. west room should be in the north too, not in the middle.",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 222368,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 40.4,
      "position": [
        5824,
        38.54,
        -129.5
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "898ad2e77f18dc1c06720bcc69e44cc7",
  "rooms": [
    {
      "authored": {
        "centre": [
          390,
          -24
        ],
        "frame": "space:rivendell-2",
        "size": [
          1,
          5
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          390,
          -24,
          -0.375
        ]
      },
      "key": "mume:5247016",
      "map_id": "105212",
      "mmapper_cell": [
        394,
        -5,
        0
      ],
      "name": "Graceful Archway"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:44:12.739Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks north (heading 0) from high above and behind, tilted about 40° down, with a 40° field of view. The player stands near the middle-lower part of the courtyard, marked by a small figure with a cyan ring. The viewed room is Graceful Archway (map id 105212).

**2. What is drawn:**
- **Ground:** A long grey-beige cobblestone courtyard runs north–south through the centre of the view and continues past the bottom edge.
- **North:** At the far end, a tall arch with orange double doors sits in a cream-white wall. A second arch stands just south of it, then a third in the middle, and a fourth near the bottom edge (south).
- **East (right):** A low cream-white wall runs along the courtyard. Beyond it, to the north-east, is a wooden deck with an octagonal gazebo-like structure, and a green-roofed building lies to the east and south-east.
- **West (left):** A cream wall borders the courtyard. Beyond it are dense trees and shrubs, and a dirt path runs down the far left. A dark dirt patch lies on the ground in the middle-left, against the west wall.
- **Props and figures:** A small figure stands near the west wall in the middle-north area. The mapper minimap is in the top right.
- **Labels:** The bug-report box reads "…om should be in the north too, not in the middle."

**3. What looks wrong against the request:**
- The west opening/dirt patch sits in the middle of the west wall. The request says the west connection should be in the north, not the middle.
- The courtyard's arches and paving run the full length into the south. The request wants the room mostly as filler to the south, with the northern part (where the east connections are) as the placement point. Here the arches and detail are spread evenly along the whole length.
- The east connection to the deck appears at the upper-right, north of the middle, so it roughly matches the request.

Also seen: the room extends beyond the bottom edge, and the wall pieces on the right have a gap in the lower area, which may be an overlap.

**4. Likely target:** Graceful Archway (105212), most likely its west opening and overall footprint. Confidence is moderate (about 70%) that the request concerns the west opening placement, and lower that it concerns the full extent of the room.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1701.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by MAPEDIT.1588

The same report of the user, already built there and handed over for the bake of 29 December
