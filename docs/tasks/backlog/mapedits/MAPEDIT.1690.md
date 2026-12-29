---
id: "MAPEDIT.1690"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a23d6226b679f7494db228f3d0f4e438"
requested_at: "2026-12-29T00:23:15Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "MAPEDIT.1588"
---

# MAPEDIT.1690 — same here, placement point should be north

## Request and captured context

```json
{
  "context": {
    "current_room": "101335",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "101335"
  },
  "created_at": "2026-12-29T00:23:15Z",
  "description": "same here, placement point should be north",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 207486,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 355.4,
      "looking_down_degrees": 42.4,
      "position": [
        5952.47,
        36.59,
        -188.87
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "a23d6226b679f7494db228f3d0f4e438",
  "rooms": [
    {
      "authored": {
        "centre": [
          398,
          -22
        ],
        "frame": "space:rivendell-2",
        "size": [
          1,
          6
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          398,
          -22,
          0.0968379974365234
        ]
      },
      "key": "mume:11512999",
      "map_id": "101335",
      "mmapper_cell": [
        392,
        -19,
        0
      ],
      "name": "Steep Path through the Vineyards"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:23:21.773Z"
  }
}
```

## What the picture shows

1. **View:** The camera looks roughly north (heading 355°) from high above, tilted about 42° down over the path of room 101335, Steep Path through the Vineyards. The player is probably in this room, since it is the current and viewed room.

2. **What is drawn:**
   - **Ground:** A pale gravel-brown path runs from the bottom centre up to the top centre, with a cyan ring marker (the placement point) on it near the lower-middle of the view, slightly south of centre. A small dark object sits just above the ring.
   - **North (far, top centre):** A white-plastered wall with a green-framed wooden gate or door. The path ends here.
   - **West (left):** Sloped vineyard terrace with a row of wooden posts and a white-capped railing along the path edge. A large green-roofed building fills the left foreground, with tiled roofs and a white-walled section further back.
   - **East (right):** A tall grey stone wall runs parallel to the path, with a green-roofed building in the lower right corner.
   - **Trees:** Trunks at the top edge, and a large fallen or leaning trunk at the lower right.
   - **Height:** Flat ground with low terrain rising on the left. No water or figures are visible.

3. **What looks wrong against the request:** The request says the placement point should be north. The ring sits in the lower middle of the path, south of the gate at the far north end, so it is not at the north side of the room. It should move up the path toward the white gate. This is my reading of the request, which is short.
   - **Also seen:** The dark object above the ring may be a stray prop or a bench, which I cannot identify at this size. The green-roofed building in the left foreground overlaps the path edge.

4. **Likely target:** Room 101335, Steep Path through the Vineyards (key mume:11512999). I am fairly sure about the room, since it is the viewed room in the overlay. I am less sure which piece the placement point belongs to: it is most likely the north gate or the path's north exit, but this is a guess from the picture.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1690.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by MAPEDIT.1588

The same report of the user, already built there and handed over for the bake of 29 December
