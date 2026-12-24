---
id: "MAPEDIT.1503"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e73c57bc62228d3a91c1ec687ebd7860"
requested_at: "2026-12-19T23:48:58Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Check half-width room limits against the south wall and cutaway state."
deep_check: "Revisit 3926 at the reported camera and from adjacent rooms after exit and return. The inn has a continuous south wall."
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "House Kit", "House kit", "a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
landed: "89cca6448a11 2026-12-22"
landed_work: "e545d9f8942c"
user_word: {"quote": "close", "day": "2026-12-24", "source": "the verification session: the user's answer to whether to close the 15 passes the tool refused", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1503 — wall south is gone

## Request and captured context

```json
{
  "context": {
    "current_room": "3926",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3926"
  },
  "created_at": "2026-12-19T23:48:58Z",
  "description": "wall south is gone",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 290844,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        3117.5,
        21.39,
        -395.9
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "e73c57bc62228d3a91c1ec687ebd7860",
  "rooms": [
    {
      "authored": {
        "centre": [
          220.75,
          -9
        ],
        "frame": "space:fornost-erain",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          221,
          -9,
          0
        ]
      },
      "key": "mume:13131583",
      "map_id": "3926",
      "mmapper_cell": [
        221,
        -9,
        0
      ],
      "name": "The Crown of Arnor Inn"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:49:04.113Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading 0), tilted about 46° down, at height about 21 from a point above the room's south-east area. The viewed room is 3926, The Crown of Arnor Inn. Only that room is captured, so any other walls are unlabelled.

**What is drawn:**
- **Ground:** Grey-brown cobblestone covers the whole scene, both inside and outside the room.
- **Walls:** Pale stone walls form the room. The west wall runs north-south down the left side. A north wall runs across the top with a recessed window or niche in its left part and a fireplace with a glowing hearth near its right. An internal divider runs north-south down the middle, and a lower stone wall segment continues along the centre-right. The east wall runs along the right side, with a barred window on it.
- **Props:** Dark furniture stands along the west wall (a cabinet and a chest). A bench sits in the middle-south. A lit brazier or hearth sits near the bottom centre. A checkered board lies on the floor at the lower right. A figure, probably the player, stands in the centre-left, with a teal ring marking its position.
- **Outside the room:** Dead trees, lamp posts and a few crates appear on the open ground north and west.

**What looks wrong against the request ("wall south is gone"):**
- **South wall, left half:** Across the bottom of the room, from the west wall to the centre divider (roughly the lower-left quarter of the picture), there is no wall. The floor runs straight to the picture edge. This matches the request.
- **South wall, right half:** A faint, semi-transparent slab runs along the bottom right (under the east part of the room). It looks like a ghosted or partly rendered wall, not a solid one. This is ambiguous.
- **Also seen:** The lower end of the centre divider stops abruptly at the bottom edge. The south-east corner post looks slightly detached from the east wall.

**Likely target:** Room 3926 (The Crown of Arnor Inn, key mume:13131583). I am fairly confident (about 80%) the request concerns its south wall, since that is the only captured room and the south edge is missing or faded. I am less sure whether the missing part is the whole south wall or only the western section.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- The inn has a continuous south wall.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for house prototype review. Preserve the Fornost exterior and entrance. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1503.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Inspect the inn south side at 3926 and confirm the wall stays present across the cutaway. Keep individual visual acceptance pending.

## Outcome pending visual review, 2026-12-21

Release 3695962465 contains wall and lining on both sides of 3887 north and 3926 south. Only one side owns a crown. Local 9c3b5a3c5a shares visibility between enclosed rooms on the same storey in the same frame. Hold for the two-sided in-game check and a picture on the corrected build.

## Note 2026-12-21

Fornost 3926/3887 on ed272faa163e. DeepSeek review and independent Godot offline check with retained instance transforms. 11 of 11 mesh samples hit from each side along the actual common span at eye level. storage/topics/feat-633/review-43/face-final.txt. Check cutaway and original camera in face-review.views after clearance.

## Note 2026-12-21

Pictures on main f8f05de054, 2026-12-21, original camera, read by the lead and by an independent reviewer. PART: the south wall shows only as the cutaway's ghost here. One view facing south from 3926 decides.

## Closed by the user, 2026-12-24

> close

Source: the verification session: the user's answer to whether to close the 15 passes the tool refused. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
