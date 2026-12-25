---
id: "MAPEDIT.1341"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "56d7a0dc9a465a6fdd46e463180cb98f"
requested_at: "2026-12-01T21:51:15Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1341 — the paper thin canyon walls are not good. raise more height in the neighbour rooms use connector spa

## Request and captured context

```json
{
  "context": {
    "current_room": "112027",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "112027"
  },
  "created_at": "2026-12-01T21:51:15Z",
  "description": "the paper thin canyon walls are not good. raise more height in the neighbour rooms use connector space in botrh rooms drop the height of the walls A BIT. but make it look more realistic",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 181888,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 279.4,
      "looking_down_degrees": 58.9,
      "position": [
        9231.9,
        85.06,
        647.5
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "56d7a0dc9a465a6fdd46e463180cb98f",
  "rooms": [
    {
      "authored": {
        "centre": [
          600.25,
          -75
        ],
        "frame": "",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          600,
          -75,
          1.76418137550354
        ]
      },
      "key": "mume:8037931",
      "map_id": "112027",
      "mmapper_cell": [
        600,
        -75,
        0
      ],
      "name": "Bottom of a Chasm"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-01T21:51:41.384Z"
  }
}
```

## What the picture shows

**View:** The camera looks roughly west (heading 279°, a little north of west), tilted about 59° down, from a high position over the chasm. The viewed room is 112027, "Bottom of a Chasm" (map cell 600, -75, 0). The player is most likely standing in this room.

**What is drawn:**
- **Floor:** The viewed room is a sunken pale sand-grey floor running up the centre of the picture.
- **Walls:** Tall, dark grey-green stone walls with hard vertical faces border the floor. The longest runs down the left of the view (roughly south) from the top centre to the bottom centre. Another wall runs down the right side of the floor (roughly north), with a stepped block at its top.
- **North/far side:** Terraced rock and low ledges rise at the top centre. A shallow pale slab sits between the two wall runs.
- **Surroundings:** Dark green trees and scrub fill the edges, with pale boulders on the lower right and left. Pale dirt paths run across the open ground.
- **Markers:** A small up-arrow stands on the floor at about the centre-left. A second arrow sits on the right wall near the top centre, pointing down-right.

**What looks wrong against the request:**
- The walls of the viewed room (112027) are the tall dark runs on the left and right of the floor. They look taller and more slab-like than the request wants. The request says to drop them a bit and make them look more realistic.
- The walls look like flat extruded boxes with sharp edges and no weathering, which fits the complaint about paper-thin canyon walls.
- The terraced rock at the top centre looks low and thin, which is probably where the neighbour rooms should be raised (guess).

**Also seen:**
- Arrow markers stand on the floor and wall for exits.
- A grey flat slab sits at the bottom centre.
- Wall blocks overlap at the top centre and at the right corner.

**Likely target:** The viewed room 112027 is the main target, with high confidence. The neighbour rooms are not named in the context, so I cannot identify them by id; the raised-wall terraces to the north are a guess.

_Read at intake on 2026-12-02 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Canyon rule 2026-12-21

The user decided the default: a walked path across a canyon goes down some, not much, and is never its deepest room (ADR 0451, built by FIX.1400). The hand lines in the map-edit package of 2026-12-21 stay for this place.

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. 112027 4.39, 112026 4.27, rim 112028 14.57; south broad land with foot and top dress; no ticket owns "more realistic rock" Owed: a picture after the next bake (look: m1341:112027:orbit:180:0.7:50).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
