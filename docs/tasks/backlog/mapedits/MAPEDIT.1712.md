---
id: "MAPEDIT.1712"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f657e272d30fd56bef1527908177c465"
requested_at: "2026-12-29T00:51:35Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "FIX.2247"
---

# MAPEDIT.1712 — also cannot see through the room here

## Request and captured context

```json
{
  "context": {
    "current_room": "11599",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11599"
  },
  "created_at": "2026-12-29T00:51:35Z",
  "description": "also cannot see through the room here",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 203072,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 355.4,
      "looking_down_degrees": 55.3,
      "position": [
        2926.8,
        28.63,
        2534.46
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "f657e272d30fd56bef1527908177c465",
  "rooms": [
    {
      "authored": {
        "centre": [
          209,
          -192
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          209,
          -192,
          -1
        ]
      },
      "key": "mume:5147125",
      "map_id": "11599",
      "mmapper_cell": [
        214,
        -200,
        0
      ],
      "name": "Outside the West Gate of Tharbad"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:51:42.009Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks roughly north (heading 355°, so north is up on the map and the view's left is west). It is elevated (height about 28.6) and tilted down about 55°, looking along a north-south street into the viewed room, Outside the West Gate of Tharbad (map id 11599). The player appears to stand in this room, which has exits east and west.

**2. What is drawn:**
- **Ground:** A grey cobbled street runs away from the camera, with brown dirt verges on both sides. Grass lies to the far left (west), and sand or dirt lies to the far right (east).
- **Walls:** Tall pale stone walls with grey-blue masonry line the left (west) and right (east) sides of the street, rising to the far end. They form a corridor.
- **Obstruction:** A large, dense, brownish-grey haze fills the middle and far part of the street, like a dust cloud or plume. It hides the street beyond the near cobbles.
- **Buildings:** A building with a slate roof sits at the lower right (near east).
- **Labels:** A floating label "← The Greyflood" points left (west), matching the river in the room text.
- **Props and figures:** A dark figure or object is visible near the bottom centre, close to the camera.

**3. What looks wrong:**
- The request says the room cannot be seen through. The brown haze in the middle of the room blocks the view of the street beyond it. The room text describes an opaque brown plume from the river, so the haze may be correctly modelled but should be semi-transparent or absent from the view.
- Also seen: the walls on both sides look solid and tall, so they may be part of the blockage if they are too high for the room's depth. The near-camera ground has a pale stone slab at the bottom centre that may be a floating or misplaced piece (a guess).

**4. Likely pieces:** The request most likely points at room 11599, "Outside the West Gate of Tharbad", specifically the opaque plume or haze covering its middle. Confidence is moderate (about 60%). The walls are a less likely second cause (about 25%). The request is a short follow-up to an earlier report, and I cannot confirm what it referred to.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1712.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by FIX.2247

One cause: what stands between camera and player; the room is named in a note there
