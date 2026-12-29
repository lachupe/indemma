---
id: "MAPEDIT.1604"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Ten map edits 1227"
request_id: "4c9c0cbdbbad53378717b3dc3b11fa01"
requested_at: "2026-12-29T00:04:38Z"
reporter: "86c4c606"
verification: {"visual": "In 5118 the way down is an open hole with the stair seen in it, no lid."}
topic_plan: "self"
fast_check: "tests of the changed module"
deep_check: "landing gate and pictures after the bake"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
stage: "handed-over"
branch: "mapedit/shaft-walls-1229@41a28bc8f42091ae38c87fead616d5d9a019570b"
worktree: "mume3d-last-mapedits-1229"
stage_note: "handed over, needs no bake"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "Ten map edits 1227", "machine": "archalpha", "worktree": "mume3d-last-mapedits-1229", "branch": "mapedit/shaft-walls-1229@41a28bc8f42091ae38c87fead616d5d9a019570b", "started": "2026-12-29T14:21:57Z"}
---

# MAPEDIT.1604 — Exit down covered, should be open

## Request and captured context

```json
{
  "context": {
    "current_room": "5118",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5118"
  },
  "created_at": "2026-12-29T00:04:38Z",
  "description": "Exit down covered, should be open",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 188604,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 45.6,
      "looking_down_degrees": 22.8,
      "position": [
        3680.83,
        6.15,
        894.57
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "4c9c0cbdbbad53378717b3dc3b11fa01",
  "rooms": [
    {
      "authored": {
        "centre": [
          256,
          -91
        ],
        "frame": "space:weathertop-2",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:weathertop-2",
        "position": [
          256,
          -91,
          1
        ]
      },
      "key": "mume:177409",
      "map_id": "5118",
      "mmapper_cell": [
        256,
        -91,
        0
      ],
      "name": "Landing on the Long Stair"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:04:44.464Z"
  }
}
```

## What the picture shows

**View:** The camera looks northeast (heading about 46°, between north and east), tilted about 23° down. It stands at roughly standing height over the floor of the viewed room, Landing on the Long Stair (map id 5118). The room is the current room and the one in view.

**What is drawn:**
- **Floor:** Brown-tan cobblestone paving with dark mortar lines, covering the whole foreground.
- **Centre:** A circular pit about the size of a small room, with a raised pale sandstone rim. The pit is filled with flat brown dirt or soil. A small pale stone ring, looking like a flat disc or lid, sits in the middle of the dirt.
- **Walls:** Tall pale sandstone block walls run along the back and upper right. A dark, recessed carved panel is on the far wall, left of centre.
- **Right edge:** A rough, dusty brown rock mass, probably the choked stair mentioned in the room text.
- **Labels:** The room title and description are drawn over the upper left, showing exits north and down.

**What looks wrong against the request ("Exit down covered, should be open"):**
- The down exit is covered. The dirt-filled circular pit in the middle of the floor, with its stone rim and disc-like ring, appears to seal the way down. It should be an open passage instead, so the dirt fill and the disc should be removed or turned into an opening.
- The rock on the right looks like debris blocking the route, which may also need clearing if it sits on the down path.

**Also seen:** The white ring in the pit looks like a floating or flat slab sitting on top of the soil. The pit rim and dirt fill look like they overlap the floor paving with no clear transition.

**Likely target:** Room 5118, Landing on the Long Stair, its down exit. The central dirt-filled pit is the most likely piece. I am fairly confident (about 75%) in this, since the room lists a down exit and the picture shows a covered circular feature at floor level. The rock on the right is a less certain second candidate.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- In 5118 the way down is an open hole with the stair seen in it, no lid.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1604.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-29

2026-12-29: nothing lay over the shaft; its smooth brown wall read as a lid. On mapedit/shaft-walls-1229 @ 41a28bc8f4 the walls of built stair shafts show stone courses darkening downward. Pictures of 5118 (eyes and from above) and 69 are right. Landing gate running.
