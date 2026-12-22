---
id: "MAPEDIT.1398"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d1af897aae10e2f525262b5f17399efd"
requested_at: "2026-12-08T21:41:09Z"
closed: "2026-12-12"
---

# MAPEDIT.1398 — it says opening in a stone wall. I see the opening, but not the wall

## Request and captured context

```json
{
  "context": {
    "current_room": "117618",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117618"
  },
  "created_at": "2026-12-08T21:41:09Z",
  "description": "it says opening in a stone wall. I see the opening, but not the wall",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 118370,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 189.1,
      "looking_down_degrees": -0.2,
      "position": [
        3488,
        4.55,
        1136
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "d1af897aae10e2f525262b5f17399efd",
  "rooms": [
    {
      "authored": {
        "centre": [
          244,
          -106
        ],
        "frame": "space:bree",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          244,
          -106,
          0.652173936367035
        ]
      },
      "key": "mume:11144691",
      "map_id": "117618",
      "mmapper_cell": [
        244,
        -106,
        0
      ],
      "name": "Stone Passage"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T21:41:20.399Z"
  }
}
```

## What the picture shows

**View:** The camera stands at about height 4.5, looking almost level (-0.2°) with heading 189°, so it faces south, slightly west. The viewed room is Stone Passage (117618), which the camera captured.

**What is drawn:**
- **Ground:** Large tan-grey cobblestone paving fills the lower half of the picture, running into the distance. Beyond the left edge, a sandy or dirt strip appears.
- **Near right:** A dark, arch-shaped opening stands on the paving with its shadow thrown forward. It is roughly 2 units wide and is the most prominent object.
- **Right:** A large brown rocky slope or cliff rises behind the arch. A dark, low band runs from behind the arch to the right edge at about wall height.
- **Centre, far:** A dark, shadowed wall runs across the middle distance, with a tiled roof and dormers behind it.
- **Centre-right:** Pale rounded boulders, a tree crown, and a small dark post with a lantern.
- **Left:** A dark building block with a stone pillar at the left edge, a lower roofed structure, and stacked crates or barrels.
- **Figure:** A faint brownish shape may stand beside the arch at the right, but this is uncertain.
- **Sky:** Clear blue. No text labels are visible.

**What looks wrong against the request:** The request says the opening sits in a stone wall, but the arch stands alone on the paving. No stone wall connects to its left jamb, and the wall to its right is drawn almost black, so it is not clearly stone. This matches the complaint that the opening is visible but the wall is not.

**Also seen:** The dark wall to the right has no visible texture and appears to be flat black or back-face shaded. The arch casts a shadow that does not match the paving edges, and the central far wall looks detached from the arch.

**Likely target:** The Stone Passage room (117618, key mume:11144691) is the viewed room, and the arch with its adjoining wall piece is the probable subject. I am fairly confident (about 70%) about the room; the exact wall pieces are a guess.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1398.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
