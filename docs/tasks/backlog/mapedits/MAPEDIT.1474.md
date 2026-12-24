---
id: "MAPEDIT.1474"
kind: "mapedit"
status: "done"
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
landed: "01bdd0946b37 2026-12-19"
visual_proof: {"landed": "01bdd0946b37 2026-12-19", "scope": "28345e3dc4e8956cdaa16a41d4074c74a4cd4236dcabb491122d43cb7ef45e9a", "cameras": ["606|153.3:38.01:386.25:30.9:37"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1474/0118578f84d734e36ae6784493892b201faee9738e0f4edae027e83fa00931b2-2026-12-24-606-player.png", "<keep>/finds/after-pictures/MAPEDIT.1474/ac149dcde0753d8374dc8a5c07b3020d614d049102b2bcb2a2138b6bf45f85f6-2026-12-24-606-down.png", "<keep>/finds/after-pictures/MAPEDIT.1474/0d69e0696069d6db94418c180f488b09a083809868e457f81a9d9693ab41d2f5-2026-12-24-606-overview.png"], "condition": "Room below 606 placed as an instance", "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: the exit down is a clean stone-framed rectangular hatch in intact ground with the down-arrow marker, with the brown interior of the room below visible through it (606-player, 606-down); the torn terrain patch from the request picture is gone (606-overview shows the hatch at centre)"}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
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

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1474/0118578f84d734e36ae6784493892b201faee9738e0f4edae027e83fa00931b2-2026-12-24-606-player.png
- <keep>/finds/after-pictures/MAPEDIT.1474/ac149dcde0753d8374dc8a5c07b3020d614d049102b2bcb2a2138b6bf45f85f6-2026-12-24-606-down.png
- <keep>/finds/after-pictures/MAPEDIT.1474/0d69e0696069d6db94418c180f488b09a083809868e457f81a9d9693ab41d2f5-2026-12-24-606-overview.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
