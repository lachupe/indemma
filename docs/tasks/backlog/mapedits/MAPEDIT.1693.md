---
id: "MAPEDIT.1693"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "077d90c173e74e65e5ef97bdb40899d5"
requested_at: "2026-12-29T00:25:14Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
follows: "MAPEDIT.1568"
closed: "2026-12-29"
superseded_by: "MAPEDIT.1594"
---

# MAPEDIT.1693 — this exit up/down still does not work well

## Request and captured context

```json
{
  "context": {
    "current_room": "8020",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8020"
  },
  "created_at": "2026-12-29T00:25:14Z",
  "description": "this exit up/down still does not work well",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 185538,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 328.3,
      "looking_down_degrees": 27.8,
      "position": [
        5977.23,
        17.12,
        -91.14
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "077d90c173e74e65e5ef97bdb40899d5",
  "rooms": [
    {
      "authored": {
        "centre": [
          398,
          -26.75
        ],
        "frame": "space:rivendell-2",
        "size": [
          1,
          3.5
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          398,
          -27,
          -1.93206524848938
        ]
      },
      "key": "mume:14818248",
      "map_id": "8020",
      "mmapper_cell": [
        403,
        -26,
        0
      ],
      "name": "Vineyards"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:25:20.472Z"
  }
}
```

## What the picture shows

**1. View**

The camera looks northwest (heading 328°, so north is up on the map) from above, tilted about 28° down, with a 40° field of view. The view centres on Vineyards (map id 8020), which is both the current and the viewed room. The player's cyan ground ring sits at the centre-bottom of the picture, on the grass, so the player is most likely standing in 8020.

**2. What is drawn**

- **Ground:** green grass across the middle and right. The left and top-left show brown tilled earth in terraces, matching the vineyard text. A thin reddish-brown line runs across the grass on the left-centre.
- **Terraces:** a stepped row of brown earth banks runs across the upper-middle, behind the wall.
- **Wall:** a pale stone wall with arched, blue-tinted windows runs diagonally from the centre to the right-centre. Small bushes stand against its base. Stone wall pieces also sit at the far left edge.
- **Cottage:** a small timber-framed building with a dark slate roof sits at the end of the wall, right of centre. A wooden gate or fence stands further right.
- **Large building:** a pale stone building with a grey-green roof fills the lower right, close to the camera.
- **Figure:** a small brown humanoid stands on the grass near the centre-bottom, beside the cyan ring.
- **Arrows:** two small floating arrows sit on the ground near the cottage, one pointing up (about x 1262, y 405) and one pointing down (about x 1287, y 380). These are exit markers.

**3. What looks wrong**

- **Exit arrows:** the up and down markers stand as loose arrows on the ground near the cottage, not attached to a room edge. The room text lists "up" but no "down" exit, so the down exit is most likely missing from the room data. This matches the request ("this exit up/down still does not work well").
- **Also seen:** the bug-report box in the centre shows the request text. The overlay also shows the map ID 8020 with a room name, so no other labels are broken.

**4. Likely target**

Room 8020, "Vineyards", is the captured room and the most likely subject. The up and down arrows near the cottage are the pieces the request points at. Confidence is high for the room and moderate for the missing down exit.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1693.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by MAPEDIT.1594

The same report of the user, already built there and handed over for the bake of 29 December
