---
id: "MAPEDIT.1388"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f7dfdc095d110ad188d20c259771f92c"
requested_at: "2026-12-08T21:19:27Z"
landed: "62ba87491e16 2026-12-09"
asked_user: "2026-12-16 62ba87491e16 803d41cea051d55d the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
superseded_by: "MAPEDIT.1457"
closed: "2026-12-16"
---

# MAPEDIT.1388 — broken ground to the north. I guess it is a miniature with an icon? Still broken

## Request and captured context

```json
{
  "context": {
    "current_room": "6559",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "6559"
  },
  "created_at": "2026-12-08T21:19:27Z",
  "description": "broken ground to the north. I guess it is a miniature with an icon? Still broken",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 263334,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 1.6,
      "looking_down_degrees": 21.9,
      "position": [
        5407.17,
        25.41,
        474.72
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "f7dfdc095d110ad188d20c259771f92c",
  "rooms": [
    {
      "authored": {
        "centre": [
          364,
          -63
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
          364,
          -63,
          2.78277850151062
        ]
      },
      "key": "mume:13373470",
      "map_id": "6559",
      "mmapper_cell": [
        364,
        -63,
        0
      ],
      "name": "Rock Hill"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T21:19:37.749Z"
  }
}
```

## What the picture shows

**View:** The camera looks roughly north (heading 1.6°) and tilts down about 22°, from a height of about 25 units. The player stands in the foreground, at the near edge of a dark slab. The viewed room is Rock Hill (6559), per the context. The camera position (x 5407, z 475) is far from the room's display position (364, -63), so the frames may differ and the room match is not certain from position alone.

**What is drawn:**
- **North (ahead, centre):** A flat, dark blue-grey rectangle, uniform in colour and unlike the surrounding ground. It fills the area from the player's position up to a ruined stone tower standing on it.
- **Centre:** A cylindrical, weathered stone tower, roughly 3 to 4 times the player's height, with broken courses and rubble at its base. It sits on the dark slab, not on the sandy ground.
- **Player (south, near centre):** A figure in leather armour, with a cyan ring on the ground at its feet and a small lit item at its hand.
- **Ground around the player:** Pale sand, scattered grey rocks and small shrubs. A lighter grey, mottled patch lies to the east (right) of the player and extends toward the slab's east edge.
- **Pale lines:** Thin light lines on the ground form a rough grid to the south-west and south-east, plus a curved line at the bottom edge.
- **West (left):** A low grey stone wall runs east-west across the left middle, with a broken section at its far-left end.
- **East (right) and far:** Scattered conifers and broadleaf trees, shrubs, and sloping grassland. Dense forest fills the background.

**What looks wrong against the request:**
- The dark slab north of the player is the likely "broken ground". It is a flat, untextured plane with no visible terrain under it. It appears to sit above or cut into the ground, and it is the element that does not match the surroundings.
- The tower on the slab reads as a prop or miniature rather than terrain. This fits the user's guess that it is a miniature with an icon.

**Also seen:** The grey mottled patch by the player and the pale grid lines look like overlay or texture artefacts. The wall ends on the left look abruptly cut.

**Likely target:** Rock Hill (6559), the viewed and current room. Confidence is moderate for the room, and moderate to high that the dark slab north of the player is the broken piece.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1388.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-16 by MAPEDIT.1457

A fresh request on the same room (MAPEDIT.1457, 2026-12-16) carries its ask; the page shows the new one only (FIX.791 step 6).
