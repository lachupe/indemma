---
id: "MAPEDIT.1692"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f39d31627f6eb2f27dde84022e2d078e"
requested_at: "2026-12-29T00:24:48Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "MAPEDIT.1596"
---

# MAPEDIT.1692 — Annoying, when i look this way and press W, I end up in the legendhome south, but it looks like i wo

## Request and captured context

```json
{
  "context": {
    "current_room": "101335",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "101335"
  },
  "created_at": "2026-12-29T00:24:48Z",
  "description": "Annoying, when i look this way and press W, I end up in the legendhome south, but it looks like i would actually go down, i assume",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 161212,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 180.1,
      "looking_down_degrees": 8.1,
      "position": [
        5952,
        2,
        -208
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "f39d31627f6eb2f27dde84022e2d078e",
  "rooms": [
    {
      "authored": {
        "centre": [
          398,
          -22
        ],
        "frame": "space:rivendell-2",
        "size": [
          1,
          6
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          398,
          -22,
          0.0968379974365234
        ]
      },
      "key": "mume:11512999",
      "map_id": "101335",
      "mmapper_cell": [
        392,
        -19,
        0
      ],
      "name": "Steep Path through the Vineyards"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:24:54.341Z"
  }
}
```

## What the picture shows

**View:** The camera stands on the path in Steep Path through the Vineyards (map id 101335, the viewed and current room) and looks south (heading 180°). It sits raised, tilted about 8° down, with a 72° field of view.

**What is drawn:**
- **Ground:** A pale brown gravel path runs from the bottom centre toward the middle distance, where it bends away and rises gently.
- **Left (east side, near to far):** A tall grey stone retaining wall topped with greenery and trees, rising above the path.
- **Right (west side, near to far):** A wooden railing on stone posts follows the drop-off toward the valley. Beyond it is a slope of green terrain.
- **Ahead, far:** Two dark wooden gatehouse-like structures stand near centre, with a dark pitched-roof building to the right. A pale wall or fence line runs toward the right horizon.
- **Sky and distance:** Blue mountains and a hazy valley fill the upper frame.
- **Labels in the 3D view:** A floating "Vineyards" label sits over the centre. A hover tooltip reads "up: Steep Path through the Vineyards", over the central gate area.
- **Interface:** The bug report box holds the player's typed text, and the minimap shows the Rivendell area.

**What looks wrong against the request:** The player says pressing W while facing south takes them to the south neighbour, though the scene reads as a descent. The tooltip labels the hovered exit as "up", not "down", and the room's exit list reads "west, down" without a visible south-going path marker. The likely error is the exit direction data for this room, where the down exit or the south link (sent into the legendhome room) seems mislabelled or mis-stored. The path ahead does not visibly drop, so the sloped ground is not clearly the cause.

**Also seen:** The "up" tooltip and floating "Vineyards" label overlap the centre gate. Nothing else appears broken, and no floating or sunken geometry is visible.

**Captured rooms:** The request most likely points at Steep Path through the Vineyards (101335). I am fairly confident (about 80%) because it is the only captured room and the viewed room. The legendhome room the player reaches is not in the context, so I cannot give its id.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1692.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by MAPEDIT.1596

The same report of the user, already built there and handed over for the bake of 29 December
