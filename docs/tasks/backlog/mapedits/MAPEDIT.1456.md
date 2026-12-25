---
id: "MAPEDIT.1456"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e6af049246623a2320c3d29a1becfbdd"
requested_at: "2026-12-16T17:09:24Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1456 — The exits down in miniatures often do that. Make this small place an instance. Why is it a miniature

## Request and captured context

```json
{
  "context": {
    "current_room": "102652",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "102652"
  },
  "created_at": "2026-12-16T17:09:24Z",
  "description": "The exits down in miniatures often do that. Make this small place an instance. Why is it a miniature in the first place? So i mean this room, U and U E",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "4379b54355cfab0849d82025f365675ff56024773ce1e650e7f08b1c4215bfae",
    "source": "map"
  },
  "picture": {
    "bytes": 47278,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 342.1,
      "looking_down_degrees": 25.2,
      "position": [
        2544.98,
        6.3,
        716.04
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "e6af049246623a2320c3d29a1becfbdd",
  "rooms": [
    {
      "authored": {
        "centre": [
          183,
          -80
        ],
        "frame": "space:an-elegant-kitchen",
        "size": [
          1,
          1
        ],
        "storey": -2
      },
      "display": {
        "frame": "",
        "position": [
          185,
          -79,
          0.445586949586868
        ]
      },
      "key": "mm:102652",
      "map_id": "102652",
      "mmapper_cell": [
        183,
        -81,
        -1
      ],
      "name": "A Stuffed Food Storage"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-16T17:09:34.831Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks roughly north (heading 342°, slightly west of north), tilted down about 25° and held at a moderate height. The viewed and current room is 102652, "A Stuffed Food Storage" (mmapper cell 183, -81, -1). The player stands near the centre of the paved patch.

**2. What is drawn**
- **Ground:** A cobblestone paving patch in warm tan and brown, lit from the centre, sitting on dark grass. Its edges end abruptly in the dark void, especially along the south and west sides.
- **Rocks:** A ring of large rounded boulders surrounds the paving. They are pale grey and tan, some as tall as the wall, and they are far larger than the player figure. Grass tufts sit between them.
- **Boundary:** A wooden rail fence runs along the upper-left. A stone wall with a wooden gate runs across the top-right, beyond the rocks.
- **Props:** Two dark wooden logs or planks lie on the paving, one near the top-right edge and one at the left edge.
- **Figure and marker:** The player stands centre-left of the patch, with a small lantern glow and a teal ring beneath the feet.
- **Labels:** A small white up-arrow glyph lies on the paving near the top-centre, just right of the upper boulders.
- **Stairs, water, cliffs, doors:** None visible.

**3. What looks wrong against the request**
- **Boulders and player scale:** The boulders are far too large for the player figure, which is why the place reads as a miniature. The request asks to make this room an instance, which would need the scale fixed, not only the exits.
- **Up-arrow glyph:** The arrow on the paving stands for an exit marker. The request mentions "U" and "U E", which suggests up exits. Nothing shows a stair or opening upward, so the arrow is the only sign of an up exit.
- **Also seen:** The paving slab appears to float above the dark ground, with no visible edge or wall at its southern and western sides. Logs and rocks overlap the paving edge.

**4. Likely target**
Room 102652, "A Stuffed Food Storage" (the only captured room). I am fairly sure of this, since it is both the viewed and current room. I am less sure whether "U and U E" means the up exit alone or an up-east pair; that is a guess from the glyph.

_Read at intake on 2026-12-16 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Root cause (2026-12-16)

A drawing fault, not only this place: FIX.380 (miniature audit: this space to an instance), FIX.1192 (way down drawn as a slab).

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1456.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Status 2026-12-23

Checked in the baked data of today: it looks met. 102650-102652 in instance space:an-elegant-kitchen; FIX.1192 needs verification for the way's look Owed: a picture after the next bake (guard tests/test_specs_apply.py).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
