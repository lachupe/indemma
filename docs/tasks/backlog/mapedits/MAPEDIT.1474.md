---
id: "MAPEDIT.1474"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7dd80c4008089f029b1670287a8704ee"
requested_at: "2026-12-18T22:49:57Z"
verification: {"visual": "Room below 606 placed as an instance"}
topic_plan: "self"
fast_check: "place_by_hand.py check + test_specs_apply"
deep_check: "quick_gate --landing + bake + visual check"
implementers: ["agy-ca702afd"]
stage: "gate"
branch: "mapedit/1474-1475-lake-shore-606-1219@01bdd0946b371a427211af753f344a5e1bc643db"
stage_note: "NEEDS BAKE; quick_gate --landing PASS, handover_check OK"
assignment: {"session": "agy-ca702afd", "machine": "archalpha", "started": "2026-12-19T02:31:20Z"}
---

# MAPEDIT.1474 — exit down is tearing the terrain. For one, this is a bug. For other, room below should likely be an 

## Request and captured context

```json
{
  "context": {
    "current_room": "606",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "606"
  },
  "created_at": "2026-12-18T22:49:57Z",
  "description": "exit down is tearing the terrain. For one, this is a bug. For other, room below should likely be an instance",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 253254,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 30.9,
      "looking_down_degrees": 37,
      "position": [
        153.3,
        38.01,
        386.25
      ]
    },
    "format": "webp",
    "height": 1080,
    "width": 1920
  },
  "request_id": "7dd80c4008089f029b1670287a8704ee",
  "rooms": [
    {
      "authored": {
        "centre": [
          36,
          -58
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
          36,
          -58,
          3.99286675453186
        ]
      },
      "key": "mume:11862807",
      "map_id": "606",
      "mmapper_cell": [
        36,
        -58,
        0
      ],
      "name": "On the Shore of a Lake"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "10947ad3",
    "client_version": "0.2.3",
    "world_key": "",
    "received_at": "2026-12-18T22:50:05.066Z"
  }
}
```

## What the picture shows

**View:** The camera is at (153.3, 38.0, 386.3), looking north-north-east (heading 30.9°) and tilted 37° down, with a 40° field of view. The viewed room is 606, "On the Shore of a Lake", at (36, -58, 4). It sits ahead and slightly left of the camera, in the centre of the frame.

**What is drawn:**
- **Centre:** A dark blue pond fills the middle of the room. A small wooden hut stands on a raised platform at the pond's east side.
- **Below the pond (south):** A black pit opens under the water's south-west edge, with tan earth walls around it.
- **Walls:** Tan earth embankments wrap the pond on the north, east and south sides. A tall pale cliff runs along the east and south-east edge of the room.
- **Path:** A line of flat grey stone slabs runs south from the pond base.
- **North:** Yellow-green grass with scattered trees and bushes.
- **Figure:** The player's cyan ring sits on a bush just south-east of the pond, near the stone path.
- **Exit markers:** Blue arrows mark exits: one pointing up at the pond's west edge, one pointing up on the north grass, and one pointing up-left at the bottom-left. Red crosses appear at the north grass, bottom-left and near the north-west edge.

**What looks wrong against the request:**
- The black pit under the pond's south-west edge is the torn terrain. It looks like the down exit has cut a hole through the ground and water instead of showing a stair or opening. This matches "exit down is tearing the terrain."
- The room below cannot be seen in this picture, so I cannot confirm whether it is drawn as an instance.

**Also seen:**
- Dark flat wedge shapes float over the north grass (near the top centre).
- Wall pieces overlap at the north-east of the pond.
- Stone slabs near the pit look sunken.

**Likely target:** Room 606, "On the Shore of a Lake" (map id 606). I am highly confident, since it is the only captured room and the viewed room. The room below the down exit is not in the captured context, so I cannot name it.

_Read at intake on 2026-12-19 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Room below On the Shore of a Lake (606) is placed as an instance (hand spec via place_by_hand.py); terrain tearing bug tracked in FIX.1276.

Capture rooms: 606

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1474.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Root cause (2026-12-19)

Terrain tearing bug tracked in FIX.1276; this MAPEDIT covers making the room below 606 an instance.
