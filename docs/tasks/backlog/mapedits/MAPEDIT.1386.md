---
id: "MAPEDIT.1386"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "41b49dd74448d8530cd674a5a80dbf17"
requested_at: "2026-12-08T21:18:26Z"
landed: "62ba87491e16 2026-12-09"
asked_user: "2026-12-16 62ba87491e16 a67e68a73ac9d40d the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.1386 — THis room below got to have walls.

## Request and captured context

```json
{
  "context": {
    "current_room": "6562",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "6562"
  },
  "created_at": "2026-12-08T21:18:26Z",
  "description": "THis room below got to have walls.",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 33776,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 358.4,
      "looking_down_degrees": 47.3,
      "position": [
        5408.81,
        31.36,
        452.04
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "41b49dd74448d8530cd674a5a80dbf17",
  "rooms": [
    {
      "authored": {
        "centre": [
          364,
          -62
        ],
        "frame": "space:fortress",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "",
        "position": [
          364,
          -62,
          1.54076087474823
        ]
      },
      "key": "mume:12522787",
      "map_id": "6562",
      "mmapper_cell": [
        363,
        -62,
        0
      ],
      "name": "Beneath the Fortress"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T21:18:33.032Z"
  }
}
```

## What the picture shows

1. **View:** The camera looks roughly north (heading 358°) from high above, tilted about 47° down, so the top of the picture is north. The viewed room is 6562, "Beneath the Fortress", and the player's figure (with a cyan ring under it) stands on its floor near the centre-south of the tile.

2. **What is drawn:**
   - **Ground:** A large, flat, dim brown tile fills the middle of the picture. A thin white dashed line outlines its edges.
   - **Perimeter:** No walls stand on the tile's edges. Dark boulders, rock piles and trees sit just outside the dashed outline on all sides, forming a ring.
   - **North-east corner (far side, right of centre):** A short, pale, cracked stone block rises from the ground near the north edge. It looks like a low wall section or a masonry block, not a full wall.
   - **Icon:** A small upward arrow floats on the ground just left of the stone block, which looks like an up-exit marker.
   - **Figure:** The player's figure with a cyan selection ring is near the centre.

3. **What looks wrong against the request:** The request says this room "got to have walls". The room tile has no walls along its north, east, south or west edges. The only solid structure is the stone block in the north-east corner, which seems to be a single piece rather than a wall line. The room's boundary is open ground that runs into the surrounding rock ring.
   - **Also seen:** The up-arrow stands in the open ground as an exit marker. The dashed outline is drawn on the ground, and the grey and dark outside area is unbuilt scenery beyond the tile.

4. **Likely target:** Room 6562, "Beneath the Fortress". It is the viewed and current room, and the request's words match its open, wall-less tile. I am fairly sure (about 80%) the request refers to this room. The stone block in the north-east corner is a guess for what the user means by walls, but it may be a single prop rather than a wall segment.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1386.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
