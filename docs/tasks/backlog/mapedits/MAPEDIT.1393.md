---
id: "MAPEDIT.1393"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c6d8bd27b1f8935897f91e5064b32bf6"
requested_at: "2026-12-08T21:31:24Z"
landed: "62ba87491e16 2026-12-09"
asked_user: "2026-12-16 62ba87491e16 751ffde454456abf the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.1393 — The kits are mixed here as well. one wall is white, the other gray

## Request and captured context

```json
{
  "context": {
    "current_room": "3919",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3919"
  },
  "created_at": "2026-12-08T21:31:24Z",
  "description": "The kits are mixed here as well. one wall is white, the other gray",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 104402,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 238.4,
      "looking_down_degrees": -5.4,
      "position": [
        3107,
        1.55,
        -448
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "c6d8bd27b1f8935897f91e5064b32bf6",
  "rooms": [
    {
      "authored": {
        "centre": [
          220,
          -7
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
          220,
          -7,
          0
        ]
      },
      "key": "mume:7470293",
      "map_id": "3919",
      "mmapper_cell": [
        220,
        -7,
        0
      ],
      "name": "Western End of Market Square"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T21:31:31.022Z"
  }
}
```

## What the picture shows

**View:** The camera stands near ground level (height 1.55) and looks southwest (heading 238.4°), tilted down about 5°, with a 72° field of view. The viewed room is 3919, "Western End of Market Square". The camera position (3107, -448) is far from that room's display position (220, -7, 0), so the room link is uncertain.

**What is drawn:**
- **Ground:** a paved plaza of tan and beige curved cobbles, with dark mortar lines.
- **Near right (west-facing side of the view):** a long building with a dark brown-black roof and dark walls. Its right end has a tall, dark wall panel with a white vertical strip along its left edge (around x 1395–1420), and a dark ornate column or statue with a rounded top at the right edge (x 1480–1640).
- **Centre:** a second dark building block with a lower wall, separated from the first by a gap. Through the openings, a tan or light brown wall is visible behind, and a dark urn or barrel sits near x 1220.
- **Far left:** several buildings with blue-grey walls and dark roofs, plus dark lamp posts or hitching posts (around x 85, 290, 345).
- **Sky:** clear blue. No figures are visible.

**What looks wrong against the request** ("one wall is white, the other gray"):
- The request says the two walls should differ in colour, one white and one grey. In the picture, the near dark wall and the far blue-grey walls are different tones, but neither is clearly white. The only white element is the thin vertical strip on the right pillar, at x about 1395–1420, which may be the "white" wall the request means.
- Also seen: the near buildings are very dark (almost black), so their wall colour is hard to read. The white strip looks like a trim or edge rather than a whole wall.

**Likely target:** Room 3919 (Western End of Market Square, map id 3919). Confidence is low to moderate: the viewed room is named, but the camera position does not match its coordinates. The most likely piece is the right-hand building's wall and its white edge strip (guess).

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1393.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
