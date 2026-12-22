---
id: "MAPEDIT.1427"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "db85897bcb9f71d979396a66250d2467"
requested_at: "2026-12-11T12:15:29Z"
landed: "24d2ebd8d58d 2026-12-12"
asked_user: "2026-12-16 24d2ebd8d58d d8b8cc0b5dc9d278 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
superseded_by: "MAPEDIT.1462"
closed: "2026-12-18"
---

# MAPEDIT.1427 — why is this an extra room? It should be in the same space as rooms north

## Request and captured context

```json
{
  "context": {
    "current_room": "5704",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5704"
  },
  "created_at": "2026-12-11T12:15:29Z",
  "description": "why is this an extra room? It should be in the same space as rooms north",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 21214,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 344,
      "looking_down_degrees": 31.2,
      "position": [
        4886.13,
        53.65,
        634.95
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "db85897bcb9f71d979396a66250d2467",
  "rooms": [
    {
      "authored": {
        "centre": [
          329.875,
          -69.25
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          1.25,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          330,
          -69,
          0
        ]
      },
      "key": "mume:9229105",
      "map_id": "5704",
      "mmapper_cell": [
        325,
        -74,
        0
      ],
      "name": "The Entrance Hall of the Temple"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-11T12:15:35.251Z"
  }
}
```

## What the picture shows

**View:** The camera looks roughly north (heading 344, slightly west of north) from high above and to the east, tilted down about 31°. The viewed room is 5704, The Entrance Hall of the Temple. It is the small walled courtyard in the foreground, and the camera is looking at it.

**What is drawn:**
- **Viewed room (foreground centre):** A square courtyard enclosed by waist-high stone walls with a pale, sandy floor. Two dark brown blocky pillars or stands sit inside, one left and one right of centre. A small figure stands near the centre-front.
- **South wall:** Has a gap in the middle, the room's exit, with the figure just inside it.
- **North side (behind the courtyard):** A roofed passage with a sloped brown roof runs from the courtyard's north-east area up to the main building complex.
- **Buildings (far, north):** A long low building with a brown thatched roof on the left, a larger roof block in the centre, and a hip-roofed building to the right (east). They have stone walls.
- **Ground:** Olive green. A dark blue-grey water or dark-ground area fills the west side with a jagged edge. Rock outcrops sit at the far left edge.
- **Label:** A yellow letter "S" floats at the courtyard's south-west corner.

**What looks wrong against the request:** The request says room 5704 should sit in the same space as the rooms to the north. The courtyard looks separated from the northern buildings: the roofed passage appears to end short of the courtyard's north wall, with ground visible between them. This is a guess from the angle.

**Also seen:** A dark, flat slab extends west from the long building's west end, out over the dark water. The rock at the far left looks like it floats above the ground.

**Likely subject:** Room 5704 (The Entrance Hall of the Temple, map id 5704, mmapper cell 325, -74, 0) is the most likely target, with moderate confidence. The northern rooms are not in the context, so I cannot name them or their ids.

_Read at intake on 2026-12-11 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1427.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-17 by MAPEDIT.1462

A fresh request on the same room (MAPEDIT.1462, 2026-12-17) carries its ask; the page shows the new one only (FIX.791 step 6).
