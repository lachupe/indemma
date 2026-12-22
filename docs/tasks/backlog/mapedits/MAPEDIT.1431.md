---
id: "MAPEDIT.1431"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "bb66b295b384ca31a19199b891d559bd"
requested_at: "2026-12-11T12:18:09Z"
landed: "008a9fd767e4 2026-12-12"
superseded_by: "MAPEDIT.1448"
closed: "2026-12-12"
---

# MAPEDIT.1431 — The ceiling is lost, but not quite in the dark

## Request and captured context

```json
{
  "context": {
    "current_room": "5609",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5609"
  },
  "created_at": "2026-12-11T12:18:09Z",
  "description": "The ceiling is lost, but not quite in the dark",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 20738,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 308.1,
      "looking_down_degrees": -77.3,
      "position": [
        4835,
        -8.06,
        512
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "bb66b295b384ca31a19199b891d559bd",
  "rooms": [
    {
      "authored": {
        "centre": [
          328,
          -67
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          1,
          1
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          328,
          -67,
          -2
        ]
      },
      "key": "mume:13678238",
      "map_id": "5609",
      "mmapper_cell": [
        331,
        -71,
        0
      ],
      "name": "Underground Crypt"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-11T12:18:15.505Z"
  }
}
```

## What the picture shows

**View:** The camera looks northwest (heading 308°) and steeply down (about 77° below horizontal) with a 72° field of view. Height is not clear from the picture. The viewed room is Underground Crypt (5609), the only captured room. The camera position in the JSON does not match the room's display coordinates, so the exact spot is uncertain.

**What is drawn:**
- **Left side:** rough, brown, rock-like texture, probably wall or ground, lit dimly.
- **Left-centre:** three light-brown rectangular blocks, one small and slanted above two larger ones. They look like stone or wooden props, possibly stacked, but this is a guess.
- **Centre and most of the frame:** a flat, near-black grey field with no visible shading, edges or detail.
- **Right and bottom:** pure-black wedges with sawtooth edges, and a brown rock texture in the bottom-right corner.
- **Bottom-left:** spiky dark shapes along the lower edge.

**What looks wrong against the request:**
- The request says the ceiling is lost. The centre of the view, where a ceiling would sit overhead, is a flat grey field rather than rock or lit stone, so the ceiling appears missing.
- The request says "not quite in the dark". The grey is not pure black, so the missing surface may be unlit geometry rather than an empty void. This is a guess.

**Also seen:**
- Black sawtooth wedges along the right and bottom edges, which look like broken or back-facing faces.
- The left blocks may be floating props, since their position relative to the floor cannot be judged.
- Overall the scene is too dark to confirm the geometry.

**Likely target:** Underground Crypt (map id 5609). Confidence is moderate, because it is the only captured room and the rock textures fit a crypt. The missing-ceiling reading is a fair guess, and the identity of the blocks is low confidence.

_Read at intake on 2026-12-11 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1431.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-12 by MAPEDIT.1448

A fresh request on the same room (MAPEDIT.1448, 2026-12-12) carries its ask; the page shows the new one only (FIX.791 step 6).
