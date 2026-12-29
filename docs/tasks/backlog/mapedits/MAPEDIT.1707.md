---
id: "MAPEDIT.1707"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e2d39e29085570c6dbf9795c5b7db869"
requested_at: "2026-12-29T00:48:51Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "MAPEDIT.1591"
---

# MAPEDIT.1707 — actually northern room, which is in the sewers instance already may be placed to the north. This wil

## Request and captured context

```json
{
  "context": {
    "current_room": "11532",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11532"
  },
  "created_at": "2026-12-29T00:48:51Z",
  "description": "actually northern room, which is in the sewers instance already may be placed to the north. This will solve some issues i guess. sewers then starts N D",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 219738,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 8.4,
      "looking_down_degrees": 65,
      "position": [
        3014.33,
        84.04,
        2515.39
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "e2d39e29085570c6dbf9795c5b7db869",
  "rooms": [
    {
      "authored": {
        "centre": [
          214.75,
          -190
        ],
        "frame": "space:tharbad",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          215,
          -190,
          0
        ]
      },
      "key": "mume:4289277",
      "map_id": "11532",
      "mmapper_cell": [
        214,
        -191,
        0
      ],
      "name": "The Thirsty Ranger's Inn"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:48:58.061Z"
  }
}
```

## What the picture shows

**View**
The camera stands high and south of the inn, looking north (heading 8.4°, almost straight north) and tilted down 65°. The viewed and current room is The Thirsty Ranger's Inn (map id 11532), which is the building at the centre of the picture.

**What is drawn**
- **Ground:** grey-brown cobbled or paved ground around the inn, with some darker patches and dirt.
- **Inn (centre):** a stone building with a grey slate roof on the west half and a flat, pale yellow-tan section on the east half. Its south-facing front has several small windows with blue shutters. A dark wooden door sits on its near side.
- **Stairs or ramp:** a grey stepped slab in the centre-right of the courtyard, near the building.
- **North wall:** a crenellated stone town wall runs across the top of the view, with a round reddish-brown tower at upper right.
- **Dark openings:** four black square openings in a low stone wall north of the inn, near the top centre of the view.
- **Props:** two dark round shrubs or boulders in the courtyard, a small wooden crate or barrel by the inn, and some scattered objects.
- **Buildings at the sides:** a red-tiled roof at far left and dark grey buildings at right.
- **Minimap (top right):** shows many rooms and lines, with the "Tharbad" label visible, but the sewer rooms are not readable.

**What looks wrong against the request**
The request asks for the northern room, which is in the sewer instance, to be placed north of the inn. Nothing in the picture shows a sewer room or the north neighbour; the only captured room is the inn. The inn's north door is visible in the text panel, but the picture shows no sewer room attached to it.

The dark openings north of the inn could be the sewer entrance (a grate or hole), but this is a guess.

Also seen:
- A small floating arrow marker on the ground, left of centre, which may stand for an exit.
- The bug report text box is cut off and the request text is garbled.

**Likely target**
- **The Thirsty Ranger's Inn (map id 11532):** high confidence this is the room the request concerns, since it is the viewed and current room.
- **The sewer room to the north:** not among the captured rooms, so its name and id cannot be given. Low confidence on any specific piece.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1707.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by MAPEDIT.1591

The same report of the user, already built there and handed over for the bake of 29 December
