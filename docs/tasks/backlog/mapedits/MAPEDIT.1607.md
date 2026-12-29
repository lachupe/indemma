---
id: "MAPEDIT.1607"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Ten map edits 1227"
request_id: "2df061f1b765871722a2688ca136468d"
requested_at: "2026-12-29T00:11:52Z"
reporter: "86c4c606"
verification: {"visual": "In 5615 the way down is an open hole with the stair seen in it, no lid."}
topic_plan: "self"
fast_check: "tests of the changed module"
deep_check: "landing gate and pictures after the bake"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
stage: "handed-over"
branch: "mapedit/1607-built-opening-1229@7bb70f4b01c3f0bc965bf976caff2e4a58ba2c23"
worktree: "mume3d-last-mapedits-1229"
stage_note: "pictures right; gate red on FIX.2232 only"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "Ten map edits 1227", "machine": "archalpha", "worktree": "mume3d-last-mapedits-1229", "branch": "mapedit/1607-built-opening-1229@7bb70f4b01c3f0bc965bf976caff2e4a58ba2c23", "started": "2026-12-29T15:38:39Z"}
---

# MAPEDIT.1607 — exit d also covered

## Request and captured context

```json
{
  "context": {
    "current_room": "5615",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5615"
  },
  "created_at": "2026-12-29T00:11:52Z",
  "description": "exit d also covered",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 157460,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 299.3,
      "looking_down_degrees": 26.6,
      "position": [
        4835.7,
        1.55,
        480
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "2df061f1b765871722a2688ca136468d",
  "rooms": [
    {
      "authored": {
        "centre": [
          328,
          -65
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          328,
          -65,
          0
        ]
      },
      "key": "mume:10141",
      "map_id": "5615",
      "mmapper_cell": [
        328,
        -65,
        0
      ],
      "name": "On a Landing"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:11:58.172Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands inside On a Landing (map id 5615), the viewed and current room, looking west-northwest (heading 299°, so north is up on the map and the view leans toward the north-west). It is raised about 1.5 units and tilted down about 27°, so the floor fills the lower half of the picture.

**2. What is drawn:**
- **Floor:** A large round, olive-brown patch of dirt or grass covers the middle of the floor and lies across the centre of the view. Grey-brown stone flagging surrounds it.
- **Pit:** At the centre of the olive disc is a small pale stone ring with a dark opening, like a well or pit rim.
- **Walls:** Tan sandstone-brick walls rise to the far north and east and along the top of the picture. A large tan block stands at the right edge, close to the viewer.
- **Markers:** A down arrow floats at the left-centre, above the disc, and an up arrow stands at the right, beside the block.
- **Minimap (2D, not 3D):** Shows labels "The Last Bridge Fortress" and "Black Altar".

**3. What looks wrong:** The request says the down exit is "also covered". The olive dirt disc sits over the floor where the down exit should be open, and the stone pit rim is hidden under it. The down exit should be a visible opening, not a covered patch. The room text says a drop into a bottomless pit lies below, so the pit should read as an open hole.
- **Also seen:** The down marker floats above the disc rather than sitting on the opening. The up marker is detached from any visible stair. The stairwell described in the room text is not visible in the picture.

**4. Likely target:** The On a Landing room (map id 5615), specifically its down exit and the olive ground patch covering the pit. Confidence is high for the room and moderate for the exact object (the dirt disc versus the pit rim).

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- In 5615 the way down is an open hole with the stair seen in it, no lid.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1607.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-29

2026-12-29: the stone courses of 1604 do not reach 5615, whose shaft is a natural hole. Cause: the wall of every natural hole began 40 percent of the way into the dark (WayMouth.LIP_DEPTH), so it was black just below the lip. Set to 0.08 on mapedit/1607-natural-shaft-1229; pictures ordered, not yet judged.

## Note 2026-12-29

2026-12-29, second look: with the lighter wall (d00538096a) the hole at 5615 still read as a smooth brown lid from the eyes, inside a square brown rim round a round cut. Now every winding stair down in a natural room (not where the cave shell is cut) has the built round opening of 5118: mapedit/1607-built-opening-1229 @ 7bb70f4b01, which contains d00538096a. Gate and pictures ordered.

## Note 2026-12-29

Pictures of 7bb70f4b01 are right: 5615 has a round stone rim and stone courses going down (m5615, m5615o, m5615t); 5118 and the natural edge of 5619 are still right. /home/aza/mume/storage/rented/results/mapedit-1607-built-opening-1229-1229-160425-2490700
