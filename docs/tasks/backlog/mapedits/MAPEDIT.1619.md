---
id: "MAPEDIT.1619"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Ten map edits 1227"
request_id: "764188ae2c33d07034fdc72d15e7cf13"
requested_at: "2026-12-29T00:18:23Z"
reporter: "86c4c606"
verification: {"visual": "The river below 7487 is narrower and higher, in the same proportions as inside the Rivendell instance."}
topic_plan: "self"
fast_check: "tests of the changed module"
deep_check: "landing gate and pictures after the bake"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
stage: "handed-over"
branch: "mapedit/last-1229@7a0509cf912cc562863f07b941f39402458318de"
worktree: "mume3d-last-mapedits-1229"
stage_note: "handed over for the next bake"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "Ten map edits 1227", "machine": "archalpha", "worktree": "mume3d-last-mapedits-1229", "branch": "mapedit/last-1229@7a0509cf912cc562863f07b941f39402458318de", "started": "2026-12-29T14:21:53Z"}
---

# MAPEDIT.1619 — the valley needs to be adjusted. river narrowed, raised a bit more, make it look the same as the new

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
  "created_at": "2026-12-29T00:18:23Z",
  "description": "the valley needs to be adjusted. river narrowed, raised a bit more, make it look the same as the new inner one",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 253432,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 53.4,
      "looking_down_degrees": 61.3,
      "position": [
        5738.03,
        59.29,
        674.52
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "764188ae2c33d07034fdc72d15e7cf13",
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
    "received_at": "2026-12-29T00:18:29.878Z"
  }
}
```

## What the picture shows

**View:** The camera looks north-east (heading 53.4°, roughly 0° north and 90° east), tilted down about 61°, from a high oblique angle over the valley. The viewed room is High Moors (7487), which the overlay text describes as brush-covered hills with exits east and south. The player appears to stand near the rim, not in the valley floor. The label "Rivendell" floats over the middle-right of the view.

**What is drawn:**
- **Centre:** A large Rivendell building with green-tiled roofs and a blue domed roof, on a raised stone terrace at the left-centre.
- **Bridge:** A pale stone bridge runs from the building's front, down and south-east across the river, and ends in the water near the bottom-centre.
- **River:** A dark green river crosses the view diagonally from upper-right to lower-left. White foam and falling-water streaks sit on it at upper-centre and lower-centre.
- **Banks:** Brown rocky cliffs and sandy earth line both sides of the river. Large boulders stand on the upper-left and right edges.
- **Ground:** Bright green grass fills the left and far-right areas.
- **Grey panels:** Flat, pale grey-blue slabs sit east of the terrace and near the bridge's far end, partly over the banks.
- **Figures/props:** A small figure with a lantern stands on the upper-right rim.

**What looks wrong against the request:**
- The river is wide and the water surface is low relative to the banks. The request asks for it narrowed and raised a bit more.
- The grey slabs east of the terrace look like flat floating patches that overlap the banks rather than sitting in the ground.
- The bridge ends abruptly in the water rather than meeting a bank.

**Also seen:** Floating foam streaks; a possible gap between the terrace and the east bank.

**Likely target:** The request most likely points at the river and banks in the valley below High Moors (7487). This is a guess: the picture alone does not show room boundaries, and the rooms captured were only High Moors.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The river below 7487 is narrower and higher, in the same proportions as inside the Rivendell instance.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1619.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
