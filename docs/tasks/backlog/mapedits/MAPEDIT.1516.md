---
id: "MAPEDIT.1516"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e3397bc045441b62ad53917c71dbf457"
requested_at: "2026-12-19T23:55:10Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Measure wall offsets relative to both adjoining segments."
deep_check: "Revisit 11546 at the reported camera and from adjacent rooms after exit and return. The corner wall follows the room without an oversized empty strip."
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "House kit"]
landed: "cc159cf77cc9 2026-12-22"
user_word: {"quote": "close", "day": "2026-12-24", "source": "the verification session: the user's answer to whether to close the 15 passes the tool refused", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1516 — And this distance between city walls and the room - it's real bad

## Request and captured context

```json
{
  "context": {
    "current_room": "11546",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11546"
  },
  "created_at": "2026-12-19T23:55:10Z",
  "description": "And this distance between city walls and the room - it's real bad",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 130228,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 312.6,
      "looking_down_degrees": 70.2,
      "position": [
        2952.42,
        81.33,
        2467.71
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "e3397bc045441b62ad53917c71dbf457",
  "rooms": [
    {
      "authored": {
        "centre": [
          209,
          -188
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          209,
          -188,
          0
        ]
      },
      "key": "mume:9306524",
      "map_id": "11546",
      "mmapper_cell": [
        208,
        -188,
        0
      ],
      "name": "Northwest Corner of the Wall"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:55:16.490Z"
  }
}
```

## What the picture shows

**View:** The camera looks down steeply (about 70° below horizontal) from high above, on heading 312.6°, which is northwest. The viewed room is 11546, "Northwest Corner of the Wall", and the view centres on the corner of the room.

**What is drawn:**
- **Ground:** A large paved floor of grey, speckled cobbles fills the lower and central part of the picture. Outside the walls the ground is a flat, uniform olive-grey with soft dark blotches, with no visible texture or features.
- **Walls:** Two crenellated stone walls meet at a corner at the top centre. The upper-left wall runs down-left and the upper-right wall runs down-right. Both have a lit top with merlon-like battlements and a dark, shadowed outer face.
- **Corner tower:** A round stone tower with a battlemented rim sits on the corner. Its top is dark and has a small figure or object.
- **Inner edge:** A pale stone ledge or kerb runs inside each wall, between the wall base and the cobbles. Its band is wider on the left side.
- **Props and figures:** An L-shaped raised stone border (low planter or bench) sits near the bottom centre. Small clusters of dots along the right side look like shrubs or rubble. A small dark figure stands near the centre, and a small dark object lies near the left wall, around the middle-left.
- **Labels:** None visible.

**What looks wrong against the request ("the distance between city walls and the room is really bad"):**
- The paved room floor does not sit flush against the walls. A pale ledge band and a gap of olive ground separate the cobbles from the wall base. The gap is widest on the right side, where the shadowed outer ground shows between the wall and the floor.
- This is a guess from the picture alone: the request does not say whether the floor should be closer to the walls or the walls moved outward. I cannot tell from the image what the correct distance is.

**Also seen:**
- The top-left corner of the picture is an unrendered dark void.
- The ground outside the walls is featureless.

**Likely target:** Room 11546 ("Northwest Corner of the Wall", key mume:9306524) is the only captured room and is almost certainly the subject. My confidence is high for the room. Confidence in the exact wall-to-floor gap is moderate, because only the viewed room was captured and no other pieces were named.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- The corner wall follows the room without an oversized empty strip.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for house prototype review. Preserve the Fornost exterior and entrance. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1516.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. The preview paving at 11546 reached both walls from 8 to 10.2 m. Prototype 4c6fbee8d5 adds measured footings for split ramparts. Inspect the corner, roofed neighbours and gate thresholds. Keep individual visual acceptance pending.

## Outcome pending visual review, 2026-12-21

User still sees distance to the wall in Tharbad. Local 9ea4415e26 fits oversize rooms including Old Tower Street 11545. Local 1386ab7a9a brings the inner masonry to the edge up to the rampart walk, retaining the outer silhouette and clear gate. 606 checks passed in kit-stone-1221. Inspect the northwest corner and Main Street before closing.

## The user's look, 2026-12-24

On pictures of 11546, 11544 and 11502 (rented run feat-tharbad-finish-1224-1224-093800-3246102): "The rest on the pictures was good though - the wall is attached to the city, there is pedestrian zone and dirt on the road". So the distance between wall and street is accepted. What the user still faults on the same wall is its look (zigzag shadow on top, unreal blocks, smeared gate tower), in work on feat/tharbad-finish-1224.

## Closed by the user, 2026-12-24

> close

Source: the verification session: the user's answer to whether to close the 15 passes the tool refused. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
