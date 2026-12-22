---
id: "MAPEDIT.1292"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a4b179d0a7535f261a8f21039c350d5c"
requested_at: "2026-11-28T01:08:45Z"
closed: "2026-12-02"
---

# MAPEDIT.1292 — west is a guard house, not dwarven stone tower

## Request and captured context

```json
{
  "context": {
    "current_room": "13143",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13143"
  },
  "created_at": "2026-11-28T01:08:45Z",
  "description": "west is a guard house, not dwarven stone tower",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 186606,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 349.2,
      "looking_down_degrees": 47.4,
      "position": [
        4831.67,
        22.03,
        2157.98
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "a4b179d0a7535f261a8f21039c350d5c",
  "rooms": [
    {
      "authored": {
        "centre": [
          328,
          -169
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          328,
          -169,
          1.24872624874115
        ]
      },
      "key": "mume:3736581",
      "map_id": "13143",
      "mmapper_cell": [
        328,
        -169,
        0
      ],
      "name": "Rough Field"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T01:08:52.235Z"
  }
}
```

## What the picture shows

**View:** The camera sits at about (4832, 22, 2158) and looks north, slightly west (heading 349°), tilted down about 47° with a 40° field of view. The player is in and looking at Rough Field (map id 13143), which is also the current room. The player's figure is near the centre-bottom of the frame, marked by a cyan ring.

**What is drawn:**
- **Ground:** Mostly olive and grey-green grass with patchy lighter dirt. Sparse grass tufts and small dark stones are scattered across it.
- **West (left of view, near-to-mid distance):** A large grey stone cylinder, about two storeys tall, with a snow-white domed top, a dark recessed doorway or window with a square frame, and a rough, chunky rocky base. It is dwarven-style masonry, not a guard house.
- **North (far):** Tall grass and reeds, with a grey rock slab at the top-left corner.
- **East (right of view):** Upright wooden planks and a broken wooden fence running diagonally at upper right, with a dark hollow beside it. Near the right edge, a stacked wooden structure or palisade of brown planks stands close to the camera.
- **Other:** A faint teal patch at the bottom-left, possibly water or shading. No text labels are visible.

**What looks wrong against the request:** The west structure is the dwarven stone tower the request wants replaced. It should be a guard house: a smaller building with walls, a door and a roof, not a snow-capped stone drum with a rocky base.

**Also seen:** The wooden planks at the right edge look like loose slabs or a fence section standing without clear connection to the ground. The grey rock slab at the top-left looks like a stray prop. The teal patch at bottom-left is unexplained.

**Likely target:** Rough Field, map id 13143 (high confidence). The tower is a prop within this room, not a separate room. No other captured rooms are shown.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1292.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
