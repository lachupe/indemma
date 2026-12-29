---
id: "MAPEDIT.1687"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f431942cb330cb86e0ad1aac89ca6d72"
requested_at: "2026-12-29T00:19:18Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "FIX.2265"
---

# MAPEDIT.1687 — this is not really the waterfall i expected, it should be much, much higher

## Request and captured context

```json
{
  "context": {
    "current_room": "8030",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8030"
  },
  "created_at": "2026-12-29T00:19:18Z",
  "description": "this is not really the waterfall i expected, it should be much, much higher",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 193364,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 85.9,
      "looking_down_degrees": 14.3,
      "position": [
        5897.65,
        1.56,
        -47.1
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "f431942cb330cb86e0ad1aac89ca6d72",
  "rooms": [
    {
      "authored": {
        "centre": [
          398,
          -32
        ],
        "frame": "space:rivendell-2",
        "size": [
          5,
          1
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          398,
          -32,
          -2.83695650100708
        ]
      },
      "key": "mume:8229673",
      "map_id": "8030",
      "mmapper_cell": [
        398,
        -30,
        0
      ],
      "name": "Bottom of a Waterfall in the Bruinen"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:19:24.392Z"
  }
}
```

## What the picture shows

**View:** The camera stands at low height, looking roughly east (heading 85.9°) and tilted down about 14°. The viewed and current room is 8030, "Bottom of a Waterfall in the Bruinen". The player figure stands in the river near the centre of the view.

**What is drawn:**
- **Far (east, ahead):** A waterfall pours down a dark cliff ledge at the top centre, with white foam at its base. Two rows of wooden log-like posts flank the fall on the cliff top.
- **Centre:** A wide river of blue-green water runs toward the camera, with white rapids in the middle distance.
- **Left (north side of view):** A large grey stone building with a green slate roof, arched windows, and a wide flight of grey stone steps climbing to its door. Along the bank are rounded olive bushes.
- **Right (south side of view):** A long, pale grey stone wall with a stepped green terrace, reading as a flat grey slab or walkway edge.
- **Labels:** A small floating "wate…" label sits beside the river on the right, likely the watergate exit label.
- **Background:** Green hills and mist fill the upper area, outside the room.
- **HUD:** A bug report box is open with the request text.

**What looks wrong against the request:** The request says the waterfall should be "much, much higher." The fall at the top centre is short, roughly a low cliff drop, and does not match the room text's "twenty-foot sheer arc" in height. The cliff ledge it pours from is the piece to raise. The bush-lined bank and grey terrace do not relate to the waterfall.

**Also seen:** The floating "wate" label is drawn in open air beside the river. The grey terrace on the right looks like a flat slab with no clear ground edge.

**Likely target:** Room 8030, specifically the waterfall and its cliff ledge at the far end of the view. I am fairly confident (about 80%), since the request names the waterfall and this room is the viewed one. The cliff face is a guess and is not confirmed by the picture.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1687.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by FIX.2265

The same report of the user, already built there and handed over for the bake of 29 December
