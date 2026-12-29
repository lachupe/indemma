---
id: "MAPEDIT.1730"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "69e96d5e4eb517ff29181f207a8929cf"
requested_at: "2026-12-29T01:10:01Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "FIX.2268"
---

# MAPEDIT.1730 — it says garden. Is there no city wall to the west?

## Request and captured context

```json
{
  "context": {
    "current_room": "119733",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119733"
  },
  "created_at": "2026-12-29T01:10:01Z",
  "description": "it says garden. Is there no city wall to the west?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 270872,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 352.7,
      "looking_down_degrees": 34.1,
      "position": [
        3022.45,
        13.14,
        -349.77
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "69e96d5e4eb517ff29181f207a8929cf",
  "rooms": [
    {
      "authored": {
        "centre": [
          214.6875,
          -12
        ],
        "frame": "space:fornost-erain",
        "size": [
          0.375,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          215,
          -12,
          0
        ]
      },
      "key": "mume:15798492",
      "map_id": "119733",
      "mmapper_cell": [
        214,
        -12,
        0
      ],
      "name": "Tranquil Garden"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T01:10:07.856Z"
  }
}
```

## What the picture shows

**View:** The camera stands south of the scene and looks north (heading about 353°, nearly due north), tilted about 34° down, at roughly 13 units high. The viewed and current room is Tranquil Garden (map id 119733), named in the top-left text, which lists only an east exit.

**What is drawn:**
- **Ground:** Large beige-grey cobblestone floor across most of the view. A strip of green grass runs along the base of the left wall, from the lower left toward the centre.
- **West (left of view):** A tall dark grey wall with light diagonal streaks runs from the top left down toward the centre. A thin stream falls down its face near the top centre into a small blue pool at its base.
- **North (ahead):** A light stone or plaster building with a brown wooden double door, set back from the ground. A small square grate in the ground sits in front of the pool, with an up arrow and the floating label "rustedgrate".
- **East (right of view):** A line of stacked grey-yellow cylindrical drums or barrels runs north to south across the centre-right and down toward the camera.
- **Figure:** A brown-clad character stands near the lower centre, with a cyan selection ring at its feet.
- **Map (top right):** A minimap of the wider area, not part of the room itself.

**What looks wrong against the request:** The request asks whether there is no city wall to the west. The rendered west side does show a tall wall, so the wall is drawn, but it is not clear from the picture whether it is a city wall or a garden boundary. The room text describes a sheltered garden with only an east exit, so the wall's presence may not match the room's exits. Guess: the request is about this west wall being absent from the map data, or being drawn where the description says garden.

**Also seen:** The striped grey wall looks flat and slab-like, with the grass strip meeting it at a hard edge. The drum row on the right looks like a stacked obstacle rather than a wall. The grate label floats above the ground.

**Likely target:** Tranquil Garden, map id 119733. Confidence is high that this is the room in question, since it is the viewed room and the request names "garden". Confidence is moderate on the west wall being the issue.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1730.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by FIX.2268

The same report of the user, already built there and handed over for the bake of 29 December
