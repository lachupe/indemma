---
id: "FIX.1963"
kind: "fix"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: ["MAPEDIT.1539"]
owner: "Bugfixing"
request_id: "d3331b1733bb8c80f9ee55ac0e29e5c3"
requested_at: "2026-12-26T11:34:59Z"
verification: {"scenario": "The reported north door is drawn right in the room"}
topic_plan: "self"
fast_check: "rented smoke"
deep_check: "quick_gate --landing"
closed: "2026-12-27"
superseded_by: "FIX.1925"
implementers: ["740882d6-588e-4702-9566-9050322204ac", "Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "doors session"]
stage: "in-progress"
branch: "fix/1963-door-in-its-doorway-1227"
worktree: "mume3d-bf-1784"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1784", "branch": "fix/1963-door-in-its-doorway-1227", "started": "2026-12-27T01:27:05Z"}
---

# FIX.1963 — The door to the north, it is still sticking out of the doorway

## Request and captured context

```json
{
  "context": {
    "current_room": "1",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1"
  },
  "created_at": "2026-12-26T11:34:59Z",
  "description": "The door to the north, it is still sticking out of the doorway",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 128124,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 30.9,
      "position": [
        32,
        -2.29,
        42.04
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "d3331b1733bb8c80f9ee55ac0e29e5c3",
  "rooms": [
    {
      "authored": {
        "centre": [
          28,
          -36.5
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1,
          2
        ],
        "storey": -3
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          28,
          -37,
          -3
        ]
      },
      "key": "mume:9982930",
      "map_id": "1",
      "mmapper_cell": [
        26,
        -35,
        0
      ],
      "name": "Kizdin Crafts"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-26T11:35:05.996Z"
  }
}
```

## What the picture shows

**View:** The camera stands south of the room and looks north (heading 0), tilted about 31° down, at a low height (y −2.29). The player stands in the centre of the floor, in the viewed room, Kizdin Crafts (map id 1).

**What is drawn:**
- **Ground:** Large dark-tan square flagstones, lit warmly from a light near the player, with white dashed guide lines running along the floor. Beyond the room's left edge is rough brown earth and rock.
- **North wall (far):** A tall, pale stone wall with a carved band of stonework near the top. Centred in it is an arched doorway with a dark recess, and a pale grey slab sits in that arch.
- **Doorway props:** A torch in a wall bracket with a flame stands right of the doorway. A dark brown carved pedestal or block stands in front of the wall, right of centre.
- **Left of the view (west):** A stepped stone wall section with blocks and stairs, plus a dark stone post on the floor.
- **Floor markers:** A small upward arrow sits on the floor left of centre, in front of the north wall.

**What looks wrong against the request:** The request says the north door is still sticking out of the doorway. In the arch, the pale grey slab appears to stand forward of the wall face rather than sitting flush inside the opening. This is a guess from a 3D view. It should be a door set into the north doorway, flush with the wall.

**Also seen:** The floor arrow in front of the north wall looks like an exit marker, not a physical object. The dark stone post on the left and the stepped wall section may be props or overlaps; they are not clearly broken.

**Likely target:** The north exit of Kizdin Crafts (map id 1, exit north: door). I am fairly sure of the room, since the viewed room and the request's "north door" both match it. I am less sure which piece is wrong: the pale slab in the north arch is the most likely candidate.

_Read at intake on 2026-12-26 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- At Kizdin Crafts (map id 1) the north door leaf stands inside its doorway: no part of it stands in front of the doorway's face.
- A rule test fails for any leaf that stands proud of its own opening.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1539.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-27 by FIX.1925

same cause: the room's stretch doubles the way leaf's depth; FIX.1925 (edadf211ba, not yet landed) cures it, checked by render
