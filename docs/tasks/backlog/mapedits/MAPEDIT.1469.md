---
id: "MAPEDIT.1469"
kind: "mapedit"
status: "done"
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
landed: "5089b6801ff3 2026-12-20"
visual_proof: {"landed": "5089b6801ff3 2026-12-20", "scope": "9c33ede24075a006aeea417a4e167fa7401b643c7a67f1591f6f3fe9c9595d6f", "cameras": ["17787|-404.89:64.86:-501.25:348.7:48.5"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1469/99f982f9a48fdabdfadc802ab6a0f8a618081c0855b0cd28985fa1b91e698a00-2026-12-24-17787-player.png", "<keep>/finds/after-pictures/MAPEDIT.1469/d258eb46cad6a7b937573c28ede4f77dec7850b79a932a83dc91dec9d7001734-2026-12-24-17787-side-north.png", "<keep>/finds/after-pictures/MAPEDIT.1469/89ddba231131767c1bd9dcf59aa82fd74136359e163f0cb6dbed47589e647600-2026-12-24-17787-side-south.png", "<keep>/finds/after-pictures/MAPEDIT.1469/b4e6b60044a6a6db1898fd602281c6cbe225b972cae714ead89de1de1a3e04dc-2026-12-24-17787-overview.png"], "condition": "Rooms north and south of 17787 are not drawn as caves", "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: north and south of room 17787 are now built rooms, not caves \u2014 17787-side-north and 17787-side-south look through the doorways into timber-panelled, wooden-ceilinged rooms with stone walls, floor and furniture; 17787-player and 17787-overview show rectangular roofed rooms north and south where the request picture had brown cave mounds"}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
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

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1469/99f982f9a48fdabdfadc802ab6a0f8a618081c0855b0cd28985fa1b91e698a00-2026-12-24-17787-player.png
- <keep>/finds/after-pictures/MAPEDIT.1469/d258eb46cad6a7b937573c28ede4f77dec7850b79a932a83dc91dec9d7001734-2026-12-24-17787-side-north.png
- <keep>/finds/after-pictures/MAPEDIT.1469/89ddba231131767c1bd9dcf59aa82fd74136359e163f0cb6dbed47589e647600-2026-12-24-17787-side-south.png
- <keep>/finds/after-pictures/MAPEDIT.1469/b4e6b60044a6a6db1898fd602281c6cbe225b972cae714ead89de1de1a3e04dc-2026-12-24-17787-overview.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
