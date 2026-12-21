---
id: "MAPEDIT.1510"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "House kit"
request_id: "cee7d112429b8da1bcf3623da09f4921"
requested_at: "2026-12-19T23:51:53Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Check available depth, adjoining plots and the absence of a north way."
deep_check: "Revisit 11514 at the reported camera and from adjacent rooms after exit and return. A north frontage fits the street without inventing a north exit or blocking real ways."
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "House kit"]
stage: "in-progress"
branch: "fix/house-release-1221"
worktree: "mume3d-fornost-tharbad"
stage_note: "Release verification for a6577f6e0f on main. Check each reported view against the baked package after coordinator clearance. Shared walls need both sides and gates need both states."
assignment: {"session": "01a290a3-bbc2-75e1-8f13-df40e1108778", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-fornost-tharbad", "branch": "fix/house-release-1221", "started": "2026-12-21T01:25:18Z"}
---

# MAPEDIT.1510 — Add a house N?

## Request and captured context

```json
{
  "context": {
    "current_room": "11514",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11514"
  },
  "created_at": "2026-12-19T23:51:53Z",
  "description": "Add a house N?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 244086,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        3008,
        39.64,
        2600.82
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "cee7d112429b8da1bcf3623da09f4921",
  "rooms": [
    {
      "authored": {
        "centre": [
          214,
          -195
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
          214,
          -195,
          0
        ]
      },
      "key": "mume:7826068",
      "map_id": "11514",
      "mmapper_cell": [
        214,
        -196,
        0
      ],
      "name": "Main Street"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:51:58.759Z"
  }
}
```

## What the picture shows

**View:** The camera looks straight north (heading 0), tilted about 46° down, at roughly 40 units height. The viewed room is Main Street (map id 11514), and the figure at the centre of the picture is the player, standing in it.

**What is drawn:**
- **Ground:** Pale grey-beige cobblestone paving covers most of the view. Inside it are several flat, olive-grey rectangles, bordered by rubble-stone or grey-stone walls: one north-centre-right, one south-west, one south-east.
- **Walls:** A low white plastered wall runs east-west across the middle-left, ending in a square pillar at its west end. A white plastered wall with a wooden door runs along the top edge (far north), with a blue water channel beside it.
- **Buildings:** A white-walled house with a thatched roof and small windows sits at the top-left (north-west). A dark-roofed building sits at the top-right (north-east), with a stone wall at its right edge.
- **Props:** Small stone figures or posts stand near the north ring wall. A small sign or post is at the bottom-centre, near the south-west flat patch.
- **Water:** Blue channels run along the top edge, between the north wall and the paving.
- **Stairs, cliffs, labels:** None visible.

**What looks wrong against the request ("Add a house N?"):**
- The area directly north of the player is open paving with no house-sized volume, so a house to the north of Main Street would have to be added on that open stretch. The picture does not show one already there.
- **Also seen:** The olive-grey flat squares look like flat, unfinished ground patches or placeholder slabs rather than finished floor. The white wall on the left appears to meet the stone wall without a clean join.

**Likely target:** Main Street, map id 11514 (the only captured room, and the viewed and current room). Confidence is high for the room. The house is probably meant for the open paving north of it, but that is a guess from the request's wording, not something the picture shows.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- A north frontage fits the street without inventing a north exit or blocking real ways.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for house prototype review. Preserve the Fornost exterior and entrance. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1510.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Prototype f3cccc6262 fits sealed frontages on dry plots. Confirm the north facade leaves the existing routes clear and has no invented exit. Keep individual visual acceptance pending.

## Outcome pending visual review, 2026-12-21

Painted house. The shipped lower wall ends at 4.15 m and the upper starts at 4.60 m. Local a4ca0652c8 retains the missing 0.45 m floor slab across the full sealed plot. No exit changes. 44 generator and city ring tests passed. Hold for a visual check on the corrected build.

## Note 2026-12-21

DeepSeek review and independent Godot mesh check on prototype ed272faa163e. Room 11514 has continuous slab 4.15–4.60 m. All 156 samples hit across 4 faces, 3 heights and 13 offsets. Actual generated data matches generator. Evidence storage/topics/feat-633/review-43/check-slabs.txt and face-final.txt. Keep pending matched view and acceptance.
