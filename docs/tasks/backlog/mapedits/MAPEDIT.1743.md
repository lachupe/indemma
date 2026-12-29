---
id: "MAPEDIT.1743"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e220a658bfe7e630a53aa10f7f2ae5fe"
requested_at: "2026-12-29T01:17:22Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "MAPEDIT.1637"
---

# MAPEDIT.1743 — relayout this place, squeeze the front room a little bit, other the others. o dont know. this room N

## Request and captured context

```json
{
  "context": {
    "current_room": "3764",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3764"
  },
  "created_at": "2026-12-29T01:17:22Z",
  "description": "relayout this place, squeeze the front room a little bit, other the others. o dont know. this room NW and NE are silly",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 155530,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0.4,
      "looking_down_degrees": 33.8,
      "position": [
        3244.67,
        34.26,
        -413.88
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "e220a658bfe7e630a53aa10f7f2ae5fe",
  "rooms": [
    {
      "authored": {
        "centre": [
          229,
          -6
        ],
        "frame": "space:minas-brethil",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:minas-brethil",
        "position": [
          229,
          -6,
          0
        ]
      },
      "key": "mume:184276",
      "map_id": "3764",
      "mmapper_cell": [
        229,
        -6,
        0
      ],
      "name": "Inside the Gates"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T10:26:09.345Z"
  }
}
```

## What the picture shows

**View**
The camera stands south of the courtyard, at about 34 units height, looking north (heading 0.4°) and tilted about 34° down. The viewed room is Inside the Gates (map id 3764), which is also the current room. Its exits are north, east, west, and south, with a door on the south exit. The player's marker sits on the cobbled ground near the centre of the picture.

**What is drawn**
- **Ground:** Cobblestones fill the centre and foreground, in grey-brown. Pale sandy grass surrounds the courtyard, and a dirt path runs south at the bottom.
- **Near (south) side:** A long stone wall runs left to right with a wooden door on its left part. A mossy green boulder pile sits beside the door, left of centre. Two small figures stand near the lower left and right.
- **Left (NW side):** A large stone block with a flat grey roof. Its walls are plain stone with a wooden door at the base.
- **Right (NE side):** A very large stone block with a flat grey roof, extending to the right edge of the picture. A wooden staircase or ramp rises beside it.
- **Far (north) side:** A stone gate or archway with a panel above it, flanked by a taller wall. A tower-like structure with a dark wooden roof rises at upper right.
- **Props and labels:** Weapons and shields hang on the walls, as the description says. No text labels are drawn in the 3D view itself.

**What looks wrong against the request**
The request asks to squeeze the front room and reshape the NW and NE rooms, which it calls silly. The front room appears to be the near stone block with the door, and it looks wide rather than compressed. The large flat-roofed blocks at left and right (the likely NW and NE pieces) are oversized slabs that dominate the view. They are not sized to fit the courtyard.

Also seen:
- An upward arrow floats in the air near the boulder, marking an exit.
- The mossy boulder blocks the space beside the door.
- A grey stone slab stands free at the left edge, apparently detached from the walls.
- The wooden staircase at right appears to rise above its wall without a clear connection.

**Likely target**
- Inside the Gates (map id 3764): high confidence. It is the only captured room.
- The NW and NE blocks: medium confidence, as guesses from their position in the view. They are not named or given ids in the context, so I cannot name them.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1743.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by MAPEDIT.1637

Minas Brethil is laid out anew there, handed over for the bake of 29 December
