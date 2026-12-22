---
id: "MAPEDIT.1344"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ff90e821cd2007312e531756478d6805"
requested_at: "2026-12-01T22:18:44Z"
closed: "2026-12-12"
---

# MAPEDIT.1344 — make this room and actual instance and put the room above then on top of a normal proper rock

## Request and captured context

```json
{
  "context": {
    "current_room": "15690",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "15690"
  },
  "created_at": "2026-12-01T22:18:44Z",
  "description": "make this room and actual instance and put the room above then on top of a normal proper rock",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 32482,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 203.6,
      "looking_down_degrees": 17.2,
      "position": [
        5579.04,
        16.57,
        812.37
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "ff90e821cd2007312e531756478d6805",
  "rooms": [
    {
      "authored": {
        "centre": [
          383,
          -89
        ],
        "frame": "space:hidden-camp",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          374,
          -87,
          1.83943474292755
        ]
      },
      "key": "mume:14056024",
      "map_id": "15690",
      "mmapper_cell": [
        383,
        -89,
        0
      ],
      "name": "Hidden Camp"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-01T22:18:51.337Z"
  }
}
```

## What the picture shows

**View:** The camera looks south-southwest (heading 203.6°, north is 0°) and tilts down about 17° from roughly 16.6 units up. The viewed room is Hidden Camp (map id 15690), the current room, and the view appears centred on it.

**What is drawn:**
- **Ground:** Dark grey-brown, flat terrain with faint wheel-track or path lines. Dashed white lines run diagonally from the lower left toward the centre and across the lower right, probably road or path edges.
- **Walls and gates:** A wooden palisade stands across the far north side (top middle). Two wooden wall sections sit near the centre: one on the left, angled, and one on the right, with a post at its end, probably a gate or gateway.
- **Sign:** A small wooden signpost with an orange diamond sign stands in front of the central walls.
- **Rocks and props:** Dark standing rocks sit centre-left and centre-right, and a dark rock arch or boulder is at the bottom centre. A row of rounded brown boulders runs along the lower right. A dome-shaped hut or tent is behind the north palisade.
- **Terrain:** A grey cliff or escarpment runs along the right side, with dark scrub along the edges.
- **Labels and markers:** "The Bruinen" is written over the north side. Small yellow and cyan markers appear at several points, and a yellow up-arrow sits on the right ground near (1298, 400).

**What looks wrong against the request:**
- The request asks for the room to sit on top of a normal rock. The room's ground appears to lie flat on the surrounding terrain, not raised on a rock, so the rock step seems missing. This is an inference from the picture, not a clear fault.
- The walls near the centre look partly sunk into the ground.

**Also seen:** The yellow up-arrow on the right may stand for an up exit. Several small yellow markers are scattered across the scene. Dark rock shapes overlap at the bottom edge. The picture is very dark, so fine detail is hard to confirm.

**Likely target:** Hidden Camp, map id 15690. Confidence is moderate for the room itself, since it is the viewed room. Confidence is low for the exact rock piece, since no rock is clearly visible under the room.

_Read at intake on 2026-12-02 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
