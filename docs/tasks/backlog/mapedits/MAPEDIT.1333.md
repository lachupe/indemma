---
id: "MAPEDIT.1333"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c197ff86ea6ad2dc663f149c85056d42"
requested_at: "2026-12-01T21:06:15Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1333 — this peak in the west south corner is not really required. also north of the room there are strange 

## Request and captured context

```json
{
  "context": {
    "current_room": "8442",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8442"
  },
  "created_at": "2026-12-01T21:06:15Z",
  "description": "this peak in the west south corner is not really required. also north of the room there are strange stones flying in the air. Fable the stone placement and why this bugs happen!",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 155670,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 352.7,
      "looking_down_degrees": 67.7,
      "position": [
        6945.87,
        70.97,
        266.52
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "c197ff86ea6ad2dc663f149c85056d42",
  "rooms": [
    {
      "authored": {
        "centre": [
          460,
          -50.75
        ],
        "frame": "",
        "size": [
          1,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          460,
          -51,
          7.5441575050354
        ]
      },
      "key": "mume:6678254",
      "map_id": "8442",
      "mmapper_cell": [
        460,
        -51,
        0
      ],
      "name": "Broken Trail"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-01T21:06:30.573Z"
  }
}
```

## What the picture shows

**View:** The camera is near ground level looking north (heading about 353°), tilted down about 68°, at height y≈71. The viewed room is Broken Trail (map 8442). Its marker is the small red-and-teal dot near the image centre, on sandy ground.

**What is drawn:**
- **Left and centre-left:** a large dark grey rock massif. In the centre-left a tall, angular grey spire rises from the sand, with its base near the lower middle of the picture and its top near the upper middle. It is the most prominent solid shape.
- **Ground:** pale tan sand with scattered pebbles covers the left, centre and lower half. Darker tan ground runs through the middle. Pale grey-white mist patches lie on the ground at lower left and lower centre.
- **Upper right (north-east of the marker):** a large pale boulder with olive-green moss on top, with a stack of brown and tan rocks above it at the top edge.
- **Centre-top to upper right:** a row of brown rubble pieces follows a ridge along the cliff face.
- **Right edge:** several tan boulders sit against the grey wall, with a larger brown rock at the far lower right.
- **Props:** small dark stones and pebbles are scattered across the sand. Faint white lines cross the ground, probably path or room edges.

**What looks wrong against the request:**
- **The "peak in the west south corner":** this is the tall angular spire at centre-left, south-west of the marker. It is a single thin slab-like form that stands out from the cliff. Its removal is what the request asks for.
- **"Strange stones flying in the air" north of the room:** the pale boulder with moss and the stacked rocks above it appear to hover over the ground. The brown rubble row along the ridge and the tan boulders on the right also seem to float against the grey wall rather than sit on ground. This matches the request.

**Also seen:** semi-transparent grey wall planes overlap near the centre-right (around the tall slab's base), and a dark flat patch sits at the top centre, which looks like a stray floating plane. These suggest overlapping or misplaced geometry.

**Likely target:** Broken Trail (8442). I am fairly confident about the room, because it is both the viewed and current room. The spire and the floating boulders are likely pieces inside it. The exact cause of the floating stones is a guess.

_Read at intake on 2026-12-02 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Root cause (2026-12-02)

Partly covered by FIX.792: the stones flying north of the room; this ticket keeps the peak wish. The request was REQ of the root-cause folder 2026-12-02.

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. land SW 36.8 vs floor 35.5; FIX.792 done Owed: a picture after the next bake (8442 capture from list-A.tsv).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
