---
id: "MAPEDIT.1614"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Ten map edits 1227"
request_id: "09228032a176b135d42c144b869818f8"
requested_at: "2026-12-28T23:55:30Z"
reporter: "86c4c606"
verification: {"visual": "The fountain at 117078 shows running water."}
topic_plan: "self"
fast_check: "tests of the changed module"
deep_check: "landing gate and pictures after the bake"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
stage: "handed-over"
branch: "mapedit/last-1229@7a0509cf912cc562863f07b941f39402458318de"
worktree: "mume3d-last-mapedits-1229"
stage_note: "handed over for the next bake"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "Ten map edits 1227", "machine": "archalpha", "worktree": "mume3d-last-mapedits-1229", "branch": "mapedit/last-1229@7a0509cf912cc562863f07b941f39402458318de", "started": "2026-12-29T14:21:40Z"}
---

# MAPEDIT.1614 — no water in the fountains btw

## Request and captured context

```json
{
  "context": {
    "current_room": "117078",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117078"
  },
  "created_at": "2026-12-28T23:55:30Z",
  "description": "no water in the fountains btw",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 163548,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 126.4,
      "looking_down_degrees": 14.1,
      "position": [
        3488,
        3.55,
        1200
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "09228032a176b135d42c144b869818f8",
  "rooms": [
    {
      "authored": {
        "centre": [
          244,
          -110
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
          -110,
          0.434782594442368
        ]
      },
      "key": "mume:15496063",
      "map_id": "117078",
      "mmapper_cell": [
        244,
        -110,
        0
      ],
      "name": "Sign of the Prancing Pony Inn"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-28T23:55:36.922Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands above the village square at about 3.5 units height, looking south-east (heading 126°) and tilted down about 14°. The viewed room is Sign of the Prancing Pony Inn (map id 117078), which is also the current room. The player is not inside a room but looks across the square.

**2. What is drawn:**
- **Centre, foreground:** a grey stone fountain with a wide round basin, a stone rim and a tiered central pillar topped by a finial. A tooltip labelled "Fountain" sits over the basin.
- **Basin:** the inner floor of the basin is grey stone with no water surface visible.
- **Ground:** tan sandy or dirt ground around the fountain. Cobblestone paving lies to the left and reaches the foot of the inn.
- **Behind (north-west, far):** a large half-timbered inn building with white plaster, dark wooden beams and windows, filling the upper middle and right of the picture.
- **Left:** a low dry-stone wall with wooden fence posts, and a grey thatched or roofed structure beyond it.
- **Right:** a stone corner and part of a wall.
- **Top-left HUD:** the room name, exits (north, east, south, west) and the bug report box containing "no water in the fountains btw".

**3. What looks wrong against the request:**
- The fountain basin is dry. The request says the fountains have no water, so the basin should show a water surface instead of bare stone floor. This is the clear fault.
- **Also seen:** the fountain shadow is cast without any water reflection. The inn walls and paving look normal, with no grey slabs, floating pieces or gaps visible.

**4. Likely target:** The fountain prop in the square of Sign of the Prancing Pony Inn (117078). It is the only captured room, so the request almost certainly points at this room's fountain. Confidence is high for the room, moderate for the exact fountain piece, since only one fountain is visible and I cannot confirm its object id.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The fountain at 117078 shows running water.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1614.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Picture check 2026-12-29

Picture check on mapedit/last-1229, 2026-12-29 (storage/rented/results/mapedit-last-1229-1229-115807-946422/f117078b.png): the fountain has water in both basins and running jets.
