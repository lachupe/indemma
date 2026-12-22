---
id: "MAPEDIT.1508"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "House kit"
request_id: "e5e12ba75162dc06c90766cb86a1844a"
requested_at: "2026-12-19T23:51:36Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Check available depth, adjoining plots and the absence of a north way."
deep_check: "Revisit 11506 at the reported camera and from adjacent rooms after exit and return. A north frontage fits the street without inventing a north exit or blocking real ways."
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "House kit"]
stage: "in-progress"
branch: "fix/house-release-1221"
worktree: "mume3d-fornost-tharbad"
stage_note: "Release verification for a6577f6e0f on main. Check each reported view against the baked package after coordinator clearance. Shared walls need both sides and gates need both states."
assignment: {"session": "01a290a3-bbc2-75e1-8f13-df40e1108778", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-fornost-tharbad", "branch": "fix/house-release-1221", "started": "2026-12-21T01:25:17Z"}
---

# MAPEDIT.1508 — Add a house N?

## Request and captured context

```json
{
  "context": {
    "current_room": "11506",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11506"
  },
  "created_at": "2026-12-19T23:51:36Z",
  "description": "Add a house N?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 291450,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 7.1,
      "looking_down_degrees": 41.3,
      "position": [
        2982.1,
        49.86,
        2647.5
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "e5e12ba75162dc06c90766cb86a1844a",
  "rooms": [
    {
      "authored": {
        "centre": [
          213,
          -197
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
          213,
          -197,
          0
        ]
      },
      "key": "mume:12905908",
      "map_id": "11506",
      "mmapper_cell": [
        213,
        -198,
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
    "received_at": "2026-12-19T23:51:42.598Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading 7.1°, almost due north, slightly east) from a high angle, about 41° down. The viewed room is Main Street (map id 11506), which fills the centre of the picture.

**What is drawn:**
- **Ground:** A large paved courtyard of grey-beige cobbles covers most of the view. Flat olive-green ground surrounds the whole courtyard.
- **Walls:** A thick mossy stone wall runs along the south (near) edge and down the west side, with a gap at bottom-left where a wooden door sits. Whitewashed walls stand in the middle-left and centre-top.
- **Openings:** A paved path runs south out of the gap at bottom-left.
- **Grass plots:** Three sunken green squares with stone kerbs sit in the courtyard: top-right, centre, and right. A fourth plot, left of centre, holds a small wooden shrine or gazebo with a brown shingle roof and two posts.
- **Buildings at the north (far) edge:** A grey-slate-roofed whitewashed house top-left, a thatched whitewashed house top-centre with a small door, and a thatched house top-right. A stone tower with crenellations sits at top-right, and a grey-roofed whitewashed house stands at right-middle.
- **Props and figures:** A stone well with a wooden frame sits bottom-right of centre. A small figure stands near the centre, and a dark figure near the left gate. Short posts stand near the shrine.

**What looks wrong against the request:**
- The request asks for a house to the north. The north edge of the room already holds several buildings (grey-slate house, thatched houses), so any new house would have to fit into the paved strip between the centre white wall and those buildings, or the open paving left of centre. The view does not show a clearly empty plot there.

**Also seen:**
- Thatched and slate roofs are cut off at the top edge of the picture.
- A small wooden post stands in the top-left grass plot region near the gazebo.

**Likely target:** Main Street (11506) is the only captured room, so the request almost certainly refers to it. I am fairly confident (about 70%) it means the open paved strip north of the room's centre. The exact spot is a guess, since the view does not show the room's north exit or border clearly.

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

<keep>/finds/request-pictures/MAPEDIT.1508.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Prototype f3cccc6262 fits sealed frontages on dry plots. Confirm the north facade leaves the existing routes clear and has no invented exit. Keep individual visual acceptance pending.

## Outcome pending visual review, 2026-12-21

Market house at 11506. The shipped lower wall ends at 4.15 m and the upper starts at 4.60 m. Local a4ca0652c8 retains the missing 0.45 m floor slab across the full sealed plot. No exit changes. 44 generator and city ring tests passed. Hold for a visual check on the corrected build.

## Note 2026-12-21

DeepSeek review and independent Godot mesh check on prototype ed272faa163e. Room 11506 has continuous slab 4.15–4.60 m. All 156 samples hit across 4 faces, 3 heights and 13 offsets. Actual generated data matches generator. Evidence storage/topics/feat-633/review-43/check-slabs.txt and face-final.txt. Keep pending matched view and acceptance.

## Note 2026-12-22

Cause found 2026-12-22, storage topics/feat-633/review-43/claude-1221/partial-reports.md. The dark seams at the front corners are a 6 cm slit in the exported house. Being fixed on fix/partial-reports-1222.
