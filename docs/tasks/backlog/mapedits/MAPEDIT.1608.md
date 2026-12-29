---
id: "MAPEDIT.1608"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Ten map edits 1227"
request_id: "f2237a954cd509ce48f434b53552c6c7"
requested_at: "2026-12-29T00:13:04Z"
reporter: "86c4c606"
verification: {"visual": "In 5619 the stairs up and down share one shaft and take less of the floor."}
topic_plan: "self"
fast_check: "tests of the changed module"
deep_check: "landing gate and pictures after the bake"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
stage: "handed-over"
branch: "mapedit/last-1229@7a0509cf912cc562863f07b941f39402458318de"
worktree: "mume3d-last-mapedits-1229"
stage_note: "handed over for the next bake"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "Ten map edits 1227", "machine": "archalpha", "worktree": "mume3d-last-mapedits-1229", "branch": "mapedit/last-1229@7a0509cf912cc562863f07b941f39402458318de", "started": "2026-12-29T14:21:27Z"}
---

# MAPEDIT.1608 — the staircases could be adjoint and take less space in the room

## Request and captured context

```json
{
  "context": {
    "current_room": "5619",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5619"
  },
  "created_at": "2026-12-29T00:13:04Z",
  "description": "the staircases could be adjoint and take less space in the room",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 175242,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 351.2,
      "looking_down_degrees": 49,
      "position": [
        4852.36,
        8.09,
        523.45
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "f2237a954cd509ce48f434b53552c6c7",
  "rooms": [
    {
      "authored": {
        "centre": [
          329,
          -67
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          329,
          -67,
          -1
        ]
      },
      "key": "mume:7918978",
      "map_id": "5619",
      "mmapper_cell": [
        331,
        -68,
        0
      ],
      "name": "Narrow Winding Stair"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:13:11.084Z"
  }
}
```

## What the picture shows

**View:** The camera stands south of the room, looking north (heading about 351°, nearly north, slightly west). It is raised about 8 units and tilted down about 49°, with a 40° field of view. The player stands in the viewed room, Narrow Winding Stair (5619), at the foot of the central staircase.

**What is drawn:**
- **Ground:** Brown rough rock floor. The area around the player is lit warmly.
- **Walls:** Curved brown rock walls enclose the chamber on all sides. A grey arched door or slab sits on the right (east) wall, next to a label "Forest under the Ridge" with an arrow pointing east.
- **Staircase:** A large spiral cast-iron stair fills the centre and foreground (south/middle). It has a wheel-like ring and spokes around a central post, and it rises toward the ceiling.
- **Upper area:** A stone pillar with a raised ring base stands at the far (north) side, labelled "floorstone". A label "Small Chamber, 1… up" with an upward arrow sits on the left, likely marking the up exit.
- **Figure:** A dark-clad player figure stands at the stair base, with a cyan selection ring on the floor.
- **Also seen:** A grey label "mossydoor" floats at the right edge, and the map minimap shows several rooms nearby.

**What looks wrong against the request:** The request asks that the staircases be adjoining and take less space. The picture shows one large spiral staircase in the centre taking up much of the room's floor, while the stone pillar with its ring sits separately at the far north side. Its footprint is wide relative to the chamber. The request asks for the stairs to be placed together and made more compact. I cannot confirm from the picture whether the north pillar is a second staircase.

**Which pieces:** Narrow Winding Stair, map id 5619 (high confidence, it is the viewed room). The "Small Chamber" up-room is referenced by the label, but its id is not in the context, so I cannot name it. The stone pillar at the north side is a guess (moderate confidence) that it is the second staircase.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- In 5619 the stairs up and down share one shaft and take less of the floor.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1608.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
