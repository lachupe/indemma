---
id: "MAPEDIT.1710"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a7b1cb1398955cc31118ebaec67de18f"
requested_at: "2026-12-29T00:50:05Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "FIX.2247"
---

# MAPEDIT.1710 — cannot see my char now due to the upper room

## Request and captured context

```json
{
  "context": {
    "current_room": "11593",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11593"
  },
  "created_at": "2026-12-29T00:50:05Z",
  "description": "cannot see my char now due to the upper room",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 238738,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 7.3,
      "looking_down_degrees": 47.6,
      "position": [
        3021.54,
        17.39,
        2528.31
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "a7b1cb1398955cc31118ebaec67de18f",
  "rooms": [
    {
      "authored": {
        "centre": [
          215,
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
          215,
          -192,
          -1
        ]
      },
      "key": "mume:3212914",
      "map_id": "11593",
      "mmapper_cell": [
        220,
        -200,
        0
      ],
      "name": "The Greyflood"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:50:12.284Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands south of the room and looks north, with a heading of about 7° (almost due north, slightly east). It looks down about 48° from a fairly high vantage. The player's room is The Greyflood (map id 11593), and it is the viewed room.

**2. What is drawn:**
- **Ground:** Straw-strewn pale sand covers the whole floor. Cobbled paving is visible only at the far edges.
- **Walls:** Grey stone-brick walls run along the top (north) edge. A dark blue water channel cuts through the north wall area.
- **Water:** A dark blue channel at the top centre, and teal water along the right (east) edge.
- **Props:** Six brown wooden rail panels stand on the straw, arranged in a loose ring around the centre. Two more sit near the bottom right. A tall grey block stands on the right (east) side, and wooden roof beams cross the top-right corner.
- **Overlay:** A large translucent grey-white plane covers the upper-left and the centre-right of the view, with a hazy band down the right side. It sits above the floor, like an upper floor or ceiling slab.
- **Figures:** No character is visible in the view. The player's avatar sits behind the translucent plane.
- **Labels:** None in the 3D view. The top-right minimap and the bottom UI are overlays, not part of the scene.

**3. What looks wrong:**
- The translucent grey slab (upper-left and right side, over the room's central area) hides the player's character. This matches the request. It should be removed or made fully transparent so the character shows. (Likely the upper room's floor, which is not in the captured context.)
- **Also seen:** The grey slab edges cut across the wooden beams and water, and the slab looks like a floating piece without walls under it.

**4. Likely target:** The Greyflood, map id 11593. Confidence is high, since it is both the current and viewed room. The upper room is not among the captured rooms, so I cannot name or id it; the grey slab is the most likely piece the request points at.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1710.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by FIX.2247

One cause: what stands between camera and player; the room is named in a note there
