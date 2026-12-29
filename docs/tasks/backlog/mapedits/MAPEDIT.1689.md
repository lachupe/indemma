---
id: "MAPEDIT.1689"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e969ac84801ce07bb74cbd5fff29a5ba"
requested_at: "2026-12-29T00:22:40Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "MAPEDIT.1588"
---

# MAPEDIT.1689 — placement point for this room should be all N, at the T junction

## Request and captured context

```json
{
  "context": {
    "current_room": "101329",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "101329"
  },
  "created_at": "2026-12-29T00:22:40Z",
  "description": "placement point for this room should be all N, at the T junction",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 213566,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 354.3,
      "looking_down_degrees": 30.1,
      "position": [
        5808.74,
        28.09,
        -164.69
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "e969ac84801ce07bb74cbd5fff29a5ba",
  "rooms": [
    {
      "authored": {
        "centre": [
          388.75,
          -21.75
        ],
        "frame": "space:rivendell-2",
        "size": [
          0.5,
          5.5
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          389,
          -22,
          -0.0326087474822998
        ]
      },
      "key": "mume:4367437",
      "map_id": "101329",
      "mmapper_cell": [
        386,
        -19,
        0
      ],
      "name": "Path Bordered by Pine Trees"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:22:47.155Z"
  }
}
```

## What the picture shows

**1. View:** The camera is high and tilted about 30° down, facing almost due north (heading 354.3°). The viewed room is 101329, "Path Bordered by Pine Trees", which is also the current room. The player is not visible; a cyan ring marks a point on the path near the centre of the view.

**2. What is drawn:**
- **Ground:** A winding dirt path runs north-south up the centre of the view, with grass on both sides.
- **Centre and near side:** Rounded olive-green shrubs and bushes line both edges of the path. Trunks and tall trees stand at the far left and upper edge.
- **Far left (west):** A white, arched-window building with a dark green slate roof.
- **Upper right (north-east):** A grey stone wall with a wooden arched gate and a small white building behind it.
- **Lower right (south-east, near):** A paved stone plaza with cream-coloured arches and a walled edge.
- **Overlay:** A cyan ring on the path, a bug-report box with the request text, and a minimap at top right with the current cell highlighted in blue.

**3. Against the request:**
- The request says the placement point should be "all N, at the T junction". The room data lists four exits (north, east, south, west), which is a crossroads, not a T. Either the request is wrong about the room shape or the room's exits are incomplete.
- The ring sits mid-path in the view, not at a visible junction. The path shown continues straight with no branch at that spot.
- Also seen: the view is not clearly a T; no side branch is visible at the ring.

**4. Likely target:** Room 101329, "Path Bordered by Pine Trees" (mmapper cell 386, -19, 0), is almost certainly the subject, since it is the viewed and current room. Confidence is high for the room, low for which junction is meant, since the picture does not show a T.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1689.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by MAPEDIT.1588

The same report of the user, already built there and handed over for the bake of 29 December
