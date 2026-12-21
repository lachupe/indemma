---
id: "MAPEDIT.1515"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e1a4a897cbcc03b6f2b57e4447aeddc2"
requested_at: "2026-12-19T23:54:20Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Measure plot depth and neighbouring wall endpoints."
deep_check: "Revisit 11527 at the reported camera and from adjacent rooms after exit and return. The east frontage fits against a straight city wall with routes clear."
implementers: ["a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
landed: "3695962465 2026-12-21"
visual_proof: {"landed": "3695962465 2026-12-21", "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1515/742aaa07a9e432c1fbb6f783cdb017a78aae4755b34b0b34cd93d0a80be3b4c0-2026-12-21-11527-player.png", "<keep>/finds/after-pictures/MAPEDIT.1515/f9797a2ff89bd84db8713e427a9cabfb0bd63c51f9d74be59f8b50c1bc4f4d8b-2026-12-21-11527-side-east.png", "<keep>/finds/after-pictures/MAPEDIT.1515/00b0f7c262c85fb9a5a812ba04d3809cac8a56f392f42cce4f538186f53f7ac2-2026-12-21-11527-overview.png"], "scope": "6624c4c096cbf1745eebfd1940209e0d65387eed59d0e1ef50644f26b0ee4776", "condition": "Check every requested change in the reported room and inspect the whole room", "head": "982c0ce6798b76891ff43dcb8c4f2e98066778dc", "reason": "yes: 11527-side-east shows a stone gabled house with a window facing the street. Player and overview show its dark roof filling the former recess, the city wall aligned straight behind it from the corner tower past the new house, and the paved approach to the bridge clear."}
stage: "live"
stage_note: "Fresh reviewer \u00b7 verify all criteria and regressions \u00b7 tools/ticket_review.py prepare MAPEDIT.1515"
---

# MAPEDIT.1515 — I'd add a house to the east andmake city wall straight

## Request and captured context

```json
{
  "context": {
    "current_room": "11527",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11527"
  },
  "created_at": "2026-12-19T23:54:20Z",
  "description": "I'd add a house to the east andmake city wall straight",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 216814,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 8.1,
      "looking_down_degrees": 45.1,
      "position": [
        3030.9,
        65.81,
        2547.26
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "e1a4a897cbcc03b6f2b57e4447aeddc2",
  "rooms": [
    {
      "authored": {
        "centre": [
          216,
          -190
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
          216,
          -190,
          0
        ]
      },
      "key": "mume:11379534",
      "map_id": "11527",
      "mmapper_cell": [
        216,
        -191,
        0
      ],
      "name": "The Old Tower Street"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:54:25.844Z"
  }
}
```

## What the picture shows

**View:** The camera looks roughly north (heading 8.1°, slightly east) from high above, tilted about 45° down. The context names room 11527, The Old Tower Street, as the viewed room, but its display position (216, -190) is far from the camera position, so I can't confirm which room is centred.

**What is drawn:**
- **Ground:** Grey-beige cobbled street covers most of the centre. Open olive-grey grass lies beyond the walls to the north and east.
- **Walls:** A crenellated pale stone city wall runs along the top (north) edge and ends in a round tower at the top right. A stone block with a low wall sits mid-right, east of the street.
- **Buildings:** Two dark slate-grey roofs sit upper right, with a small orange-brown roofed shed beside them. Brown hipped roofs appear at left, centre, lower right and bottom centre. The bottom-centre building has an orange wooden deck.
- **Courtyard:** A small walled courtyard in the centre holds a grey stone pillar or well.
- **Water:** Teal water lies at the bottom right and bottom centre, with boulders along the shore.
- **Bridge:** A plank bridge runs south from the centre-bottom over the water.
- **Figures:** Small dark figures at about the centre and near the bottom-centre deck. A pale figure sits at bottom right.

**What looks wrong against the request:**
- The city wall is not straight. The north wall steps and jogs near its left gate and corners, and the stone block on the right juts east out of the line. The request asks for a straight wall.
- The east side is open grass with no house yet. Stepped orange outlines lie on the grass to the east, which look like wireframe terraces or artifacts.

**Also seen:** A dark blue void strip runs across the top-right corner. A dark hole sits in the wall near the bottom centre. Brown outline bands on the right look like unfinished or broken pieces.

**Likely target:** Room 11527 (The Old Tower Street), about 60% sure. The wall and the open ground east of it are the likely pieces the request means.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- The east frontage fits against a straight city wall with routes clear.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for house prototype review. Preserve the Fornost exterior and entrance. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1515.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Prototype d3fd25179e straightens the ring and fills the dry recess with a sealed house. Check 11527 and the quay after re-entry. Keep individual visual acceptance pending.

## Verification 2026-12-21: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1515/742aaa07a9e432c1fbb6f783cdb017a78aae4755b34b0b34cd93d0a80be3b4c0-2026-12-21-11527-player.png
- <keep>/finds/after-pictures/MAPEDIT.1515/f9797a2ff89bd84db8713e427a9cabfb0bd63c51f9d74be59f8b50c1bc4f4d8b-2026-12-21-11527-side-east.png
- <keep>/finds/after-pictures/MAPEDIT.1515/00b0f7c262c85fb9a5a812ba04d3809cac8a56f392f42cce4f538186f53f7ac2-2026-12-21-11527-overview.png
