---
id: "MAPEDIT.1380"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "26da7dfc0bb68c639b43657e013c24b3"
requested_at: "2026-12-08T21:04:00Z"
closed: "2026-12-11"
---

# MAPEDIT.1380 — is this some kind of filler for the missing models now? I mean, agree, this is better then placing S

## Request and captured context

```json
{
  "context": {
    "current_room": "5705",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5705"
  },
  "created_at": "2026-12-08T21:04:00Z",
  "description": "is this some kind of filler for the missing models now? I mean, agree, this is better then placing SOME model, if i asked for specific replacement.",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 247234,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        4783.68,
        52.14,
        683.02
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "26da7dfc0bb68c639b43657e013c24b3",
  "rooms": [
    {
      "authored": {
        "centre": [
          325,
          -75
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
          325,
          -75,
          1.82744562625885
        ]
      },
      "key": "mume:8937068",
      "map_id": "5705",
      "mmapper_cell": [
        325,
        -75,
        0
      ],
      "name": "Among the Ruins"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T21:04:15.058Z"
  }
}
```

## What the picture shows

**View:** The camera looks due north (heading 0) from a high, steep angle, about 46° below horizontal, with a 40° field of view. The camera position (x 4783, z 683) is far from the viewed room's display position (325, -75), so the room is probably not centred in the frame. The player marker, a small figure with a cyan ring, sits near the lower middle of the picture, which suggests the player is in or near room 5705.

**What is drawn:**
- **Ground:** Mostly green grass with patches of tan dirt. A pale dirt path runs north-south on the right of centre and curves toward the lower right.
- **Placeholder blocks:** Two flat-coloured cream/tan primitives stand in the upper centre. The left one is a box with a pitched, gabled top, like a crude house. The right one is a low, wide slab just east of it and a little south. Both are untextured and sit on the ground as simple shapes.
- **North (far):** A grey stone-and-rock ridge with a low stone wall running along the top edge. Boulders and dead trees lie along the ridge.
- **East and west (sides):** Scattered trees, bushes and boulders. The west is dry and reddish; the east is greener.
- **Small props:** Dark posts and stumps sit south-west of centre. Small white arrow glyphs appear near the slab's east side and to the left of the player.
- **Labels:** None are visible.

**What looks wrong:** The house and slab have no textures, detail or ruin geometry, which fits the request's wording. The request asks whether these are filler for missing models, so the cream blocks are most likely the placeholders in question. The white arrows are small and may be exit markers rather than scenery.

**Also seen:** The camera is far from the room's position, so the view may show nothing of 5705 but its surroundings. The overlay file is named in context but its contents are not visible.

**Likely target:** Room 5705 "Among the Ruins" (map id 5705, mmapper cell 325, -75, 0). I am fairly confident about this room because it is the viewed and current room, but I cannot tell from the picture which exact piece is the missing model. The cream house and slab are the most likely subject of the request, and I am moderately sure of that.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1380.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
