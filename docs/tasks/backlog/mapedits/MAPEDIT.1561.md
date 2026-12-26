---
id: "MAPEDIT.1561"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4c30a988fe13ae1960a55d436d82e6b4"
requested_at: "2026-12-26T22:24:18Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
closed: "2026-12-27"
superseded_by: "MAPEDIT.1557"
---

# MAPEDIT.1561 — Where s the giant natural cavern? :-/

## Request and captured context

```json
{
  "context": {
    "current_room": "25",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "25"
  },
  "created_at": "2026-12-26T22:24:18Z",
  "description": "Where s the giant natural cavern? :-/",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 138946,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        128,
        14.82,
        77.11
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "4c30a988fe13ae1960a55d436d82e6b4",
  "rooms": [
    {
      "authored": {
        "centre": [
          34,
          -38.5
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1,
          2
        ],
        "storey": -3
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          34,
          -39,
          -3
        ]
      },
      "key": "mume:10701253",
      "map_id": "25",
      "mmapper_cell": [
        32,
        -36,
        0
      ],
      "name": "Felak Mahal"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-26T22:59:53.205Z"
  }
}
```

## What the picture shows

**View:** The camera stands at the south side of the room, looking north (heading 0) and tilted about 46° down, at a height of about 15 units. The viewed room is Felak Mahal (map id 25), which is also the current room.

**What is drawn:**
- **Ground:** Large grey flagstone tiles covering the whole floor, lit warm and dim, with dark shadow patches at the left and top-right edges.
- **Walls:** Rectilinear stone-block walls at the far left and far right, each with a pillar or step-like block at its end. There is no ceiling or stalactite visible.
- **Stalagmites:** Several tall, rough, brown columns (one centre-left near the back, one left, one right near the front, one far top-left). They look like plain rock, not carved statues.
- **Sign:** A brown signpost-like object on the left, near the back wall.
- **Figures:** Two figures labelled "Dwarven cityguard" in the middle foreground, with a third figure between them (ringed, likely the target or selection). A small figure stands on the right wall.
- **Props:** Chests, barrels or benches scattered in the middle and at the far edges.

**What looks wrong against the request:** The request asks where the giant natural cavern is. The picture does not show it as a cavern: the room has flat, tiled floor and walls of cut stone blocks, and there are no visible stalactites or glowing gems. The client's own text lists the stalagmites carved as statues of Mahal as "Missing", so those appear as plain columns.

**Also seen:** The ceiling and glowing gems are absent from the render. The minimap at top right shows the room, labelled near "Blue Mountains" and "Felak Narbulum".

**Likely target:** Room 25, Felak Mahal (high confidence). It is the only captured room, and its description matches the cavern the player asks about. Whether the drawn geometry is wrong is a moderate-confidence guess, since the screenshot shows only part of the room.

_Read at intake on 2026-12-27 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1561.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-27 by MAPEDIT.1557

the same client request 4c30a988, already in work as MAPEDIT.1557
