---
id: "MAPEDIT.1618"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Ten map edits 1227"
request_id: "0520dca270718a5bfe88d1e35667b44a"
requested_at: "2026-12-29T00:16:50Z"
reporter: "86c4c606"
verification: {"visual": "From 7487 the house at Rivendell stands on land, with no air under it."}
topic_plan: "self"
fast_check: "tests of the changed module"
deep_check: "landing gate and pictures after the bake"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
stage: "handed-over"
branch: "mapedit/last-1229@7a0509cf912cc562863f07b941f39402458318de"
worktree: "mume3d-last-mapedits-1229"
stage_note: "handed over for the next bake"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "Ten map edits 1227", "machine": "archalpha", "worktree": "mume3d-last-mapedits-1229", "branch": "mapedit/last-1229@7a0509cf912cc562863f07b941f39402458318de", "started": "2026-12-29T14:21:50Z"}
---

# MAPEDIT.1618 — the building also is hanging in the air. the river and the bottom are far below

## Request and captured context

```json
{
  "context": {
    "current_room": "7487",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "7487"
  },
  "created_at": "2026-12-29T00:16:50Z",
  "description": "the building also is hanging in the air. the river and the bottom are far below",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 247896,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 64.5,
      "looking_down_degrees": 21.8,
      "position": [
        5724.2,
        31.88,
        669.71
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "0520dca270718a5bfe88d1e35667b44a",
  "rooms": [
    {
      "authored": {
        "centre": [
          386,
          -77.1666641235352
        ],
        "frame": "",
        "size": [
          1,
          0.666666984558105
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          386,
          -77,
          3.7596230506897
        ]
      },
      "key": "mume:3527910",
      "map_id": "7487",
      "mmapper_cell": [
        386,
        -77,
        0
      ],
      "name": "High Moors"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:16:56.487Z"
  }
}
```

## What the picture shows

**1. View:** The camera is high above the scene, pitched about 22 degrees down and turned to heading 64.5 degrees, between north and east and closer to east. The viewed and current room is High Moors (map id 7487). Its tile sits in the upper-left of the picture, but the camera is far from it, so the view is looking at the neighbouring area rather than standing in High Moors.

**2. What is drawn:**
- **Upper left (behind, near High Moors):** green grassy ground with grey standing stones and a brown path. Cliffs and rocky ledges rise in the upper middle.
- **Centre:** a large building with a teal domed roof and tan/olive roofs, on a pale stone ledge. Its base has no visible ground beneath it. A small tree is at its left edge.
- **Under the building and to its right:** a pale curved bridge arcs past the building's lower right side, with a grey plate or slab below the building edge. The label "Rivendell" sits on the bridge.
- **Lower centre and lower left:** a dark grey-green water surface far below, with rock walls falling away.
- **Right:** a blue-green lake or river with a waterfall at upper right, grey cliffs, and a tree at lower right.
- No figures are clearly visible. A "Tree" tooltip is at right, and a "Reset view" button sits at bottom left.

**3. What looks wrong:**
- The building in the centre hangs in the air. Nothing supports it from below, and the ground, river and bottom lie far beneath it. The request says it should sit on the ground, so the building needs terrain or a base under it, joining the ledge to the surrounding land.
- Also seen: the bridge's right end appears to end in empty air, and the grey slab under the building edge looks like a floating piece.

**4. Likely pieces:**
- The viewed room is High Moors (7487). Its context gives a precipice and "no way to climb down", which fits the gorge edge in the picture, so this is a likely reference (medium confidence).
- The floating building itself is most likely in a Rivendell room that was not captured. I cannot name its id from the context (low confidence).

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- From 7487 the house at Rivendell stands on land, with no air under it.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1618.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
