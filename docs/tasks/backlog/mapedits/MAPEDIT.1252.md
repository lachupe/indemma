---
id: "MAPEDIT.1252"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "482caa8c10ac6415c4023dc39ed3acee"
requested_at: "2026-11-28T00:08:45Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1252 — caves terrain broken and door north has no wall around it

## Request and captured context

```json
{
  "context": {
    "current_room": "110040",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "110040"
  },
  "created_at": "2026-11-28T00:08:45Z",
  "description": "caves terrain broken and door north has no wall around it",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 26824,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 339.1,
      "looking_down_degrees": 38.8,
      "position": [
        5302.04,
        21.02,
        919.63
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "482caa8c10ac6415c4023dc39ed3acee",
  "rooms": [
    {
      "authored": {
        "centre": [
          357,
          -91
        ],
        "frame": "space:smugglers-burrow",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:smugglers-burrow",
        "position": [
          357,
          -91,
          0
        ]
      },
      "key": "mume:7871354",
      "map_id": "110040",
      "mmapper_cell": [
        357,
        -91,
        0
      ],
      "name": "Smugglers' Burrow"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T00:08:57.832Z"
  }
}
```

## What the picture shows

**View:** The camera heading is 339.1°, nearly north (north-northwest), tilted about 39° down, at a fairly high vantage. It looks across the viewed room, Smugglers' Burrow (110040, the current room), toward its north side. The player's figure stands near the centre-left of the floor, marked by a cyan ring.

**What is drawn:**
- **Ground:** A flat, dark grey-brown stone floor fills the middle. A soft light pool surrounds the player.
- **North (far, centre):** An arched tan wooden door sits in a dark rock face, with a lighter stone ledge above it. Two small barrels stand near the left-centre. A tall pale stone pillar stands just left of the door, and a cave ceiling curves overhead.
- **Pillars (near):** A tall square pillar with a base stands in the left foreground. A second, larger pillar stands right of centre, near the viewer, with a stepped base.
- **West (left):** Rough dark cave rock slopes down, with a pale grey slab or ramp strip running diagonally at the left edge. A small yellow up-arrow glyph floats in the rock at upper left.
- **East (right):** Masonry walls, ledges and a railing rise on the right, with a low stone wall at the far right edge.

**What looks wrong against the request** ("caves terrain broken and door north has no wall around it"):
- The north door (arched tan wood) is set directly into the cave rock with no proper wall frame around it. Its surround is cave rock and ceiling instead of a built wall. This is the likely defect the request describes.
- The cave terrain on the left looks broken: the rock slope is abrupt and the grey slab strip at the left edge looks like a floating or misplaced piece.

**Also seen:** The yellow up-arrow glyph in the rock, which is probably a marker for an up exit. The tall pillars may overlap or clip the wall edges. Some shading is very dark, so details are uncertain.

**Likely target:** Smugglers' Burrow (map 110040). I am fairly confident (about 75%), since it is the only room captured and it is the viewed room. The north door is the most likely subject, with the left cave terrain as a secondary guess.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1252.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. 110040 is drawn by the cave shell (no side pieces); FIX.794 is in this bake Owed: a picture after the next bake (look: burrow:110040:side:north).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
