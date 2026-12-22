---
id: "MAPEDIT.1440"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8804391cad79009a89b16ff3b7e9433a"
requested_at: "2026-12-10T23:37:13Z"
closed: "2026-12-11"
---

# MAPEDIT.1440 — i dragged torch to inventory, update happened like 5-10 seconds later

## Request and captured context

```json
{
  "context": {
    "current_room": "119803",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119803"
  },
  "created_at": "2026-12-10T23:37:13Z",
  "description": "i dragged torch to inventory, update happened like 5-10 seconds later",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 74498,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        3120,
        21.39,
        -408.9
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "8804391cad79009a89b16ff3b7e9433a",
  "rooms": [
    {
      "authored": {
        "centre": [
          221,
          -8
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
          221,
          -8,
          0
        ]
      },
      "key": "mume:7690034",
      "map_id": "119803",
      "mmapper_cell": [
        221,
        -8,
        0
      ],
      "name": "Market Square"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-11T11:43:14.292Z"
  }
}
```

## What the picture shows

**View:** The camera stands high and behind the scene, looking north (heading 0) and tilted about 46° down. It is aimed at Market Square (map id 119803), which is also the viewed and current room. The player's marker sits near the lower-centre of the view, so the player is in the room's southern half, facing north.

**What is drawn:**
- **Ground:** Dark grey cobblestones fill the whole view. The texture ripples and bulges in a wavy pattern, especially across the centre and north.
- **Figures:** Three NPCs stand in the north-centre, labelled "Merchant", "Servant" and "Old man", each with a light ring underfoot. The player is a small figure with a cyan ring, centre-lower, lit by a warm glow.
- **Left (west):** A pale stone wall runs down the left edge, with a dark slab or doorway-like object near the bottom-left. A dark box sits centre-left, and a dark hanging or post-like prop is at the left-middle.
- **Right (east):** A large dark brown wooden structure fills the lower-right corner. A low dark box and a short post sit to its left.
- **South (near):** A pale grey paved strip runs north-south along the bottom-centre, between two pale walls or kerbs. A small dark object with a red glow sits at lower-centre-right, possibly a brazier or a dropped item.
- **Far north:** Dark poles or lamp posts stand along the top edge and in the middle distance.

**What looks wrong against the request:** The request concerns a torch dragged to inventory with a 5–10 second delay, so there is no direct map fault. The player's light cone may still show a lit torch. I cannot confirm this from the picture.

**Also seen:** Warped or rippled ground texture across the room. Several dark posts and boxes with unclear outlines. A possible floating or misplaced dark slab at lower-left.

**Likely target:** Market Square (119803), with about 60% confidence. The request is about an inventory update, so the map may matter less than the client's state. The red-glowing object is a low-confidence guess for the torch.

_Read at intake on 2026-12-11 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1440.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Review 2026-12-11

Closed by the bug fixes session as a duplicate of FIX.1076 (the user's 12-10 report of the same lag: "drag an item, the
inventory updates 5 s later"), landed in batch/nb3 0f595cea64 (fix/inventory-sync 69e66f0186): the inventory window moves
a dragged item to its new place at once, settles it when MUME answers and puts it back when MUME refuses
(inventory_actions_smoke check_sync). Not seen in the live game by this session; the user's next drag is the check.
