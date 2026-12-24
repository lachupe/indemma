---
id: "MAPEDIT.1496"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f22c550a245dcb36e0eee4280135471e"
requested_at: "2026-12-19T23:44:58Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Compare sky, roof group and cutaway membership along the reported route."
deep_check: "Revisit 3853 at the reported camera and from adjacent rooms after exit and return. Enclosed buildings east, north, east, south and beyond show roofs from outside. Open ruins stay open."
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "House Kit", "House kit", "a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
landed: "89cca6448a11 2026-12-22"
landed_work: "e545d9f8942c"
user_word: {"quote": "close", "day": "2026-12-24", "source": "the verification session: the user's answer to whether to close the 15 passes the tool refused", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1496 — All the rooms to the east ( E N E S and further), they do not have any roofs

## Request and captured context

```json
{
  "context": {
    "current_room": "3853",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3853"
  },
  "created_at": "2026-12-19T23:44:58Z",
  "description": "All the rooms to the east ( E N E S and further), they do not have any roofs",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 157640,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 26.1,
      "looking_down_degrees": 32.7,
      "position": [
        2996.36,
        68.82,
        -272.68
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "f22c550a245dcb36e0eee4280135471e",
  "rooms": [
    {
      "authored": {
        "centre": [
          216,
          -12
        ],
        "frame": "space:fornost-erain",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          216,
          -12,
          0
        ]
      },
      "key": "mume:9103815",
      "map_id": "3853",
      "mmapper_cell": [
        216,
        -12,
        0
      ],
      "name": "Overgrown Ruins"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:45:04.554Z"
  }
}
```

## What the picture shows

**View**

The camera looks north-east (heading 26.1°, between north and east), from high above and tilted down about 33°, across a walled town. The picture does not show the captured room 3853 (Overgrown Ruins) clearly. The camera position is far from that room's position, so I cannot tell which room the player stands in.

**What is drawn**

- **Ground:** Pale grey-brown cobbled town square in the centre, with a flat olive-grey terrain around it.
- **Walls:** Pale stone town walls with round corner towers on the left (west) and along the front (south). Several inner walls divide the right (east) side into small cells.
- **East block (right, mid-ground):** A row of small enclosed cells with wooden or tan plank floors and low walls, **open to the sky with no roofs**.
- **Buildings:** Pale stone houses with tall gabled orange-thatch roofs (centre and right), a red-walled house with a dark roof (centre), a dark-roofed stone shed (left-centre), and a row of grey-roofed houses along the back (north).
- **Props:** Small figures, a few trees, lamp posts and bollards in the square.
- **Other:** Dark brown flat slabs at lower left, a grey rocky mound at the bottom centre.

**What looks wrong**

- **East cells:** The wooden-floored rooms on the right, east of the square, have no roof pieces. This matches the request, which asks for roofs on the eastern rooms.
- **Floating stairs:** Orange striped ramps hang in the air at the far left and at the bottom right, not joined to any ground.
- **Grey slab:** A flat grey slab floats at the bottom left, under the terrain.

Also seen: a blue band along the top edge looks like a map border, and the bottom-centre rock overlaps the wall.

**Rooms**

The request most likely points at the roofless east cells on the right, not at room 3853. I am moderately sure of this. I cannot confirm any room id from the picture alone, and the captured room 3853 is not identifiable in it.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- Enclosed buildings east, north, east, south and beyond show roofs from outside. Open ruins stay open.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for house prototype review. Preserve the Fornost exterior and entrance. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1496.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Verify the barracks footprint and all connected roofs after the plot correction in 5347dc1027. Keep individual visual acceptance pending.

## Closed by the user, 2026-12-24

> close

Source: the verification session: the user's answer to whether to close the 15 passes the tool refused. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
