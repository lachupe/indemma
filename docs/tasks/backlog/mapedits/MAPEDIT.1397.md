---
id: "MAPEDIT.1397"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "94eb880c314460962bd30d60e3c00e48"
requested_at: "2026-12-08T21:40:18Z"
closed: "2026-12-12"
---

# MAPEDIT.1397 — wtf is tha, really? Make it an instance may be then? south of it should be a house

## Request and captured context

```json
{
  "context": {
    "current_room": "117692",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117692"
  },
  "created_at": "2026-12-08T21:40:18Z",
  "description": "wtf is tha, really? Make it an instance may be then? south of it should be a house",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 49514,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 11.8,
      "looking_down_degrees": 52,
      "position": [
        3443.47,
        64.89,
        1213.43
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "94eb880c314460962bd30d60e3c00e48",
  "rooms": [
    {
      "authored": {
        "centre": [
          242,
          -108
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
          242,
          -108,
          1.04347825050354
        ]
      },
      "key": "mume:9051789",
      "map_id": "117692",
      "mmapper_cell": [
        242,
        -108,
        0
      ],
      "name": "A Hillside Burrow"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T21:40:24.570Z"
  }
}
```

## What the picture shows

**View:** The camera is high, looking steeply down (about 52° below horizontal) from roughly 65 units up. It faces almost due north (heading 11.8°, a little east of north), so the top of the picture is north and the bottom is south. The player's current and viewed room is 117692, "A Hillside Burrow" (map id 117692).

**What is drawn, relative to the viewed room:**
- **Centre:** A large, dark grey-brown rocky mound, roughly oval, with a hollow on top lit orange-brown from inside. A small cyan ring marker and a small box-like prop sit inside the hollow. This is most likely the burrow itself (guess).
- **North (above):** A cobbled area with low stone walls, a few small props, a tree, and a wooden fence or planter. Beyond it, a brick building with barred windows.
- **East (right):** A cobbled street, then a timber-framed building with white beams and a dark roof, and a low wooden fence and walls.
- **West (left):** A large black-roofed building, a pale dirt road running north to south, and a wooden-planked cellar or door block.
- **South (below):** Mostly dark, shadowed ground and a grass strip. The mound's southern shadow lies across this ground. A timber-framed house sits to the lower right (southeast), not directly south.

**What looks wrong against the request:**
- The request says a house should be south of the burrow. Directly south of the mound, the picture shows empty shadowed ground, not a house. The nearest house is offset to the southeast.
- The mound's edges look soft and overlapping with the cobbled ground to the east and south, which may mean it is placed over the road (guess).

**Also seen:** Dark, unlit lighting makes details hard to read. There are small stray props and scattered debris on the ground.

**Likely target:** Room 117692, "A Hillside Burrow", is the only captured room, so the request almost certainly points at it and its southern neighbour. The request to make it an instance cannot be judged from the picture. My confidence in the placement issue is moderate.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1397.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
