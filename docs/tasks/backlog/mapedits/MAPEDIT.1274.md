---
id: "MAPEDIT.1274"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "61702a84e290e1e9911cff9b5924fb69"
requested_at: "2026-11-28T00:47:45Z"
closed: "2026-12-02"
---

# MAPEDIT.1274 — this room does not quite look like edge of the forest.

## Request and captured context

```json
{
  "context": {
    "current_room": "14653",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "14653"
  },
  "created_at": "2026-11-28T00:47:45Z",
  "description": "this room does not quite look like edge of the forest.",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 186650,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 4,
      "looking_down_degrees": 70.8,
      "position": [
        5165.76,
        104.76,
        2136.23
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "61702a84e290e1e9911cff9b5924fb69",
  "rooms": [
    {
      "authored": {
        "centre": [
          349,
          -167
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
          349,
          -167,
          7.1875
        ]
      },
      "key": "mume:2350678",
      "map_id": "14653",
      "mmapper_cell": [
        349,
        -167,
        0
      ],
      "name": "Edge of Forest"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T00:47:53.071Z"
  }
}
```

## What the picture shows

**View:** The camera looks roughly north (heading 4°), tilted about 71° down, so it is close to top-down. It sits high above the scene. The viewed room is 14653 "Edge of Forest" (display position 349, -167). A small teal ring near the centre-bottom of the tan structure marks the player's position.

**What is drawn:**
- **Centre:** a small tan/brown stone block structure with vertical walls and a flat top, sitting at the foot of a steep cliff. It looks like a built stone block or shrine, not ground with trees.
- **North (above the structure):** a steep brown rock cliff running diagonally from top-centre down to the right, with a dark cave-like opening near its base (about 890,220) and a small arch further up (about 855,135). A green grassy patch with a dark blotch sits above the cliff's western foot.
- **West (left):** flat pale grey-green ground with scattered dark green shrubs.
- **South/southwest (below and left):** a dense band of dark green trees with trunks, and a brown dirt path running diagonally through the treeline. A tan clearing lies below the trees.
- **East (right):** pale rocky ground with rounded boulders, a dark stone, and two white bone-like streaks.
- **Far north edge:** dark murky water or shadow along the top.
- **Labels:** none visible.

**What looks wrong against the request** ("does not quite look like edge of the forest"): the room's own tile is a tan stone block on rock, not forest-floor ground. The trees sit to the south-west, not on the room's tile. No trees or forest floor are directly on the marker, so the room reads more like a cliff-side ruin than a forest edge. The request gives no target wording, so I cannot say exactly what it should become.

**Also seen:** a grey slab floats at left (about 0–100, 490–640), another grey slab sits bottom-left (about 170–280, 690–800), and there are dark shadow blotches on the pale ground.

**Likely target:** room 14653 "Edge of Forest", the viewed and current room. Confidence is high that this is the room meant, moderate that the stone block is the specific fault.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1274.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
