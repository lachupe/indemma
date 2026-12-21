---
id: "MAPEDIT.1419"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits batch processing"
request_id: "febc9b87dcc72e76dd62840b2a0ab7a8"
requested_at: "2026-12-09T23:25:36Z"
stage: "in-progress"
branch: "mapedit/1221-plains-ruin"
worktree: "mume3d-me1221pkg"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits batch processing", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-plains-ruin", "started": "2026-12-21T20:25:50Z"}
---

# MAPEDIT.1419 — no exit north. its fully sealed. Who intalled who model

## Request and captured context

```json
{
  "context": {
    "current_room": "1021",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1021"
  },
  "created_at": "2026-12-09T23:25:36Z",
  "description": "no exit north. its fully sealed. Who intalled who model",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 109372,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 349.3,
      "looking_down_degrees": 42.7,
      "position": [
        692.86,
        27.67,
        582.73
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "febc9b87dcc72e76dd62840b2a0ab7a8",
  "rooms": [
    {
      "authored": {
        "centre": [
          69,
          -70
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          69,
          -70,
          0.617357313632965
        ]
      },
      "key": "mume:10937690",
      "map_id": "1021",
      "mmapper_cell": [
        69,
        -70,
        0
      ],
      "name": "Plains"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-09T23:25:42.944Z"
  }
}
```

## What the picture shows

**View:** The camera is high and tilted about 43° down, looking north (heading 349°, slightly west of north). The top of the picture is north. The player's avatar stands near the bottom centre, with a cyan ring under it, in room 1021 "Plains", which is the only captured room and the viewed room.

**What is drawn:**
- **North (ahead, slightly right):** A large stone structure of rubble masonry, about two storeys tall. Its south face is solid stone with no visible door or opening. Dark wooden beams run across its top as a roof or lintel frame, and some of the stones look partly collapsed or mossy. It sits on the ground at the centre-right of the view.
- **West / north-west (left):** A dry-stone wall runs diagonally from the structure's left side down toward the centre-left. Beyond it, a grey-brown hillside rises with grass and pale rock outcrops. Its base has a dark slab or grate near the lower left.
- **Ground:** Sandy tan earth with scattered pebbles and small tufts of grass. Several bushes sit at the far left and bottom left.
- **Far north-east:** A small stone pillar and a shrub at the top right edge.
- **No water, stairs, or visible labels** in the view.

**What looks wrong against the request:** The request says the north exit is fully sealed. The picture shows the stone structure directly north of the player, with a solid south face and no door. This matches the sealing. The request does not say what the opening should be, so I cannot say what it should become. The dry-stone wall to the west also looks like a boundary rather than an exit.

**Also seen:** The wooden beams on top look like they may be floating or sitting awkwardly on the stone walls. The dark slab at the lower left looks like a separate prop or grate.

**Likely target:** Room 1021 "Plains" (map id 1021). I am fairly sure about the room because it is the only one captured. I am less sure which piece is the sealing model: most likely the stone structure north of the player, but this is a guess from the picture alone. I cannot tell from the image who installed the model.

_Read at intake on 2026-12-10 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1419.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
