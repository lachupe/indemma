---
id: "MAPEDIT.1469"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b66b029084a0cc7f24f531c344bd2b4a"
requested_at: "2026-12-17T22:00:37Z"
verification: {"visual": "Rooms north and south of 17787 are not drawn as caves"}
topic_plan: "self"
fast_check: "Focused cave-classification rule test"
deep_check: "quick_gate --landing + bake + visual check"
implementers: ["agy-ca702afd"]
stage: "gate"
branch: "fix/1469-not-caves-17787-1219"
stage_note: "quick_gate --landing PASS, fresh review PASS; queued for 22:00 bake"
assignment: {"session": "agy-ca702afd", "machine": "archalpha", "started": "2026-12-19T18:24:11Z"}
---

# MAPEDIT.1469 — North and south are NOT CAVES

## Request and captured context

```json
{
  "context": {
    "current_room": "17787",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17787"
  },
  "created_at": "2026-12-17T22:00:37Z",
  "description": "North and south are NOT CAVES",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 29818,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 348.7,
      "looking_down_degrees": 48.5,
      "position": [
        -404.89,
        64.86,
        -501.25
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "b66b029084a0cc7f24f531c344bd2b4a",
  "rooms": [
    {
      "authored": {
        "centre": [
          0,
          0
        ],
        "frame": "space:inside-the-hut",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:inside-the-hut",
        "position": [
          0,
          0,
          0
        ]
      },
      "key": "mume:14420684",
      "map_id": "17787",
      "mmapper_cell": [
        460,
        -59,
        0
      ],
      "name": "Living Room"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-17T22:00:43.807Z"
  }
}
```

## What the picture shows

**1. View:** The camera sits high (y ≈ 65) and looks north-northwest (heading 348.7°), tilted down about 48.5°, so the room is seen from above and slightly from the south. The viewed room is Living Room (17787), the only captured room, and the player appears to be inside it.

**2. What is drawn:**
- **Floor:** Light tan wooden planks, lit by a warm lamp glow near the centre-left. Dark outdoor ground surrounds the room in olive and brown patches, with a few green specks.
- **North (top of view):** A large rough rock mass with a carved hollow or niche near its centre. It stands above the floor edge and looks like cave stone.
- **South (bottom of view):** A massive rock mass with a narrow gap or passage in its middle. A small lamp or light sits at its base. It also reads as cave stone.
- **West (left):** A lattice or wattle wall runs along the left edge of the floor.
- **East (right):** A lattice wall encloses the eastern section, with a long shadow falling across the floor. A dark figure or object stands near its south-east corner.
- **Props:** A small grey rock or sack sits at the south-west, and a few dark figures or small objects are scattered on the floor.

**3. What looks wrong against the request:**
- The request says north and south are not caves. The north rock mass (top of view) and the south rock mass (bottom of view) both look like cave stone, where they should be hut walls or openings. These are the exact pieces to fix.
- The south rock has a passage gap that looks like a cave tunnel.
- Also seen: the rock masses overhang and float past the floor edges, and the lattice walls do not meet the rock cleanly at the corners.

**4. Likely target:** Living Room (17787). I am fairly confident (about 80%) the request points at the north and south rock masses of this room. The rock geometry, not the floor or lattice walls, is what the request is about.

_Read at intake on 2026-12-17 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Rooms north and south of 17787 are not drawn as caves.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1469.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
