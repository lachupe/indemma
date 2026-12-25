---
id: "MAPEDIT.1358"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ab2df29ba8fef3ed4a5e7c2f70ac97d2"
requested_at: "2026-12-05T01:08:58Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1358 — the door does not quite fit the opening

## Request and captured context

```json
{
  "context": {
    "current_room": "5089",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5089"
  },
  "created_at": "2026-12-05T01:08:58Z",
  "description": "the door does not quite fit the opening",
  "kind": "change",
  "map": {
    "name": "map.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "map.xml"
  },
  "picture": {
    "bytes": 136278,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 35.9,
      "looking_down_degrees": 29.7,
      "position": [
        3816.09,
        8.39,
        807.91
      ]
    },
    "format": "webp",
    "height": 939,
    "width": 1669
  },
  "request_id": "ab2df29ba8fef3ed4a5e7c2f70ac97d2",
  "rooms": [
    {
      "authored": {
        "centre": [
          265,
          -85
        ],
        "frame": "space:the-old-castle-of-the-lone-lands",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-old-castle-of-the-lone-lands",
        "position": [
          265,
          -85,
          0
        ]
      },
      "key": "mume:15813364",
      "map_id": "5089",
      "mmapper_cell": [
        265,
        -85,
        0
      ],
      "name": "Cloak Room"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "10947ad3",
    "client_version": "0.0.1",
    "world_key": "",
    "received_at": "2026-12-05T01:09:06.589Z"
  }
}
```

## What the picture shows

**View:** The camera stands south-west of the room's centre and looks north-east (heading about 36°, roughly north-east on the map, with north up). It looks down about 30° from a moderate height. The viewed and current room is Cloak Room (5089), and the player stands near the centre of its floor, marked by a cyan ring.

**What is drawn:**
- **Ground:** Large grey-tan flagstones with dark mortar lines, cast with soft shadows and a few light patches.
- **Far wall (north-west, ahead-left):** Dark, rough-cut stone blocks. In the middle is an arched wooden door in a stone opening, with stone pillars on each side and a lintel above. A yellow "W" label sits just below the door, marking a west exit.
- **Right wall (north-east):** Rough stone, higher than the left wall, with a small arched wooden door set into the top-right corner of the far wall.
- **Left (south-west) side:** A tall stone wall with a stone window-like opening and a dark pillar or column standing on the floor. A wooden chair sits near it.
- **Props and figures:** A stone statue on a ledge at upper left, a wooden table at the far right edge, and the player's character in the centre.
- **Other:** A stone-framed opening with a grate-like floor at upper left. No water or stairs are visible.

**What looks wrong against the request ("the door does not quite fit the opening"):**
- The wooden door in the west opening appears to sit slightly off-centre within its stone frame. A strip of the paved floor or wall shows at its left edge, so the door looks narrower than or offset from the opening. This is my reading from perspective, not certain. If the request means the door should fill the opening, the door should be widened or re-centred to meet both pillars and the lintel.
- Also seen: the door's base sits level with the floor, but its top does not clearly meet the lintel.

**Likely target:** Cloak Room (5089), the viewed and current room, with the west door piece. I am fairly confident about the room, since it is the only captured room, and moderately confident about the door fit, which is inferred from the picture.

_Read at intake on 2026-12-05 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1358.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. 5089 has one door, NORTH (plank 2.1x3.15, look/rough gate); no west door Owed: a picture after the next bake (capture side:north (not west)).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
