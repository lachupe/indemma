---
id: "MAPEDIT.1297"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3c4c4fcacd27ac4d41a2d9f437a00e2b"
requested_at: "2026-11-28T11:27:58Z"
closed: "2026-11-29"
---

# MAPEDIT.1297 — The castle should be about 1.5 times bigger and aligned centrally to the western room

## Request and captured context

```json
{
  "context": {
    "current_room": "99279",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "99279"
  },
  "created_at": "2026-11-28T11:27:58Z",
  "description": "The castle should be about 1.5 times bigger and aligned centrally to the western room",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 233790,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 20.9,
      "looking_down_degrees": 31.3,
      "position": [
        3255.55,
        25.74,
        2269.91
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "3c4c4fcacd27ac4d41a2d9f437a00e2b",
  "rooms": [
    {
      "authored": {
        "centre": [
          230,
          -175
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
          230,
          -175,
          1.21900475025177
        ]
      },
      "key": "mume:16421366",
      "map_id": "99279",
      "mmapper_cell": [
        230,
        -175,
        0
      ],
      "name": "At the Old Well"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T11:28:04.546Z"
  }
}
```

## What the picture shows

**View:** The camera stands south-west of the scene and looks north-north-east (heading about 21°, so north is up and slightly right of centre). It is high and tilted down about 31°. The viewed room is "At the Old Well" (map id 99279), which is the only captured room. The player stands in it, just north-east of the well.

**What is drawn (viewed room 99279):**
- **Ground:** Dry, tan-brown dusty earth covers the whole room. A pale green grass strip sits in the top-right corner, beyond the room's edge.
- **Well:** Near centre-left, a dark stone ring with a wooden crank frame.
- **Track:** A pale dirt path curves from upper-centre down to the lower-left of the well.
- **Castle:** On the right-centre, a grey stone fortress on a raised square platform. It has a tall tower at the back right, a shorter turret at the back left, low walls, and a courtyard. A small tree stands on its west side.
- **Boundary and props:** Olive bushes form hedges along the left and bottom edges. A wooden fence and a grey stone wall segment are at the upper left. Large willow-like trees fill the far top-left. A small tree stands at upper-centre-left.
- **Figure:** A small reddish-brown player figure with a cyan ring, just north-east of the well.

**What looks wrong against the request:**
- The castle sits east and north of the well, toward the right side of the room. It is not centred on the room the request refers to. The request asks for it to be centred on the western room, but that room is not in the captured context, so I cannot check the target position.
- The castle looks roughly a third of the room's width. Whether it is 1.5 times too small cannot be judged from one view, since the scale of the room is not given.

**Also seen:** The grey stone wall segment at upper left looks like a free-standing slab, not attached to the hedge or fence. The bushes at the bottom edge overlap each other.

**Which pieces the request points at:**
- The castle is almost certainly the piece meant. Its position and size are the subject of the request. (Confidence: high.)
- Room 99279 is the viewed room that holds the castle. Whether the western room is part of this same map is unknown. (Confidence: low on which western room is meant, since none is captured.)

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Work 2026-11-28 (Cities Icons session, branch feat/minhiriath-cabin-trunk)

Superseded in placement by MAPEDIT.1298 (the user: "change of plans"); the castle icon is the two-cell gem.minhiriath-castle north of 11446, built from parts, to be judged live (the user: "place the castle next to the entrance and let me live-check").

## Closing note (2026-11-29, Cities Icons)

Superseded by MAPEDIT.1298 (the user: "change of plans"): the castle is the two-cell gem.minhiriath-castle north of 11446, landed s1128l and accepted to the user with 1298.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1297.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
