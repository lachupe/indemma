---
id: "MAPEDIT.1691"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "04442a15ee78520a806c1d668dc5be59"
requested_at: "2026-12-29T00:23:42Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "MAPEDIT.1596"
---

# MAPEDIT.1691 — this wall looks all broken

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
  "created_at": "2026-12-29T00:23:42Z",
  "description": "this wall looks all broken",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 159562,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 86.6,
      "looking_down_degrees": -17.8,
      "position": [
        5952,
        2,
        -208
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "04442a15ee78520a806c1d668dc5be59",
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
    "received_at": "2026-12-29T00:23:48.937Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands outside the viewed room, 101335 "Steep Path through the Vineyards", and looks east (heading about 87°, slightly toward east). It is low, about 2 units up, and tilted down about 18°. The view is at the room's edge, facing a building front.

**2. What is drawn:**
- **Ground:** Grass and bare earth in the lower right and along the bottom edge. A brown, shadowed strip lies in front of the door.
- **Centre:** A tall pale grey wall fills the middle, under a steep dark-grey pitched roof. Its face is flat and seamless.
- **Openings:** A large wooden arched door with dark panels sits low and centre. Above it, three tall pointed-arch outlines in dark stone are set into the wall.
- **Structure:** A dark horizontal beam crosses the wall at mid-height, and a wooden lintel runs across the top. Vertical dark posts hang down from the lintel.
- **Left and right:** Grey block-like masonry stands on both sides of the door, with a narrow alley or gap between them. Greenery and sky show at far left.
- **Foreground:** Pale grey slabs and boxes stand in the lower left and right.

**3. What looks wrong:**
- The wall face is a flat grey plane with the arch outlines, beams and posts drawn on top. The posts and outlines look like thin strips that do not sit into the surface, which is probably what the request means by "all broken."
- The dark beam at mid-height extends past the wall edges and appears detached.
- Several bright, thin vertical strips and slivers stand beside the door and in the lower left. These look like faces with the wrong lighting or missing geometry.
- Also seen: the pale slabs and boxes in the foreground look like floating or unfinished pieces, and the left-side masonry has hard, unjoined edges. The brown strip before the door may be a stray ground patch.

**4. Likely target:** Room 101335, "Steep Path through the Vineyards" (current and viewed room). I am fairly sure of the room, since the picture shows the room's own building front. I am less sure which wall piece is meant. It is probably the large central wall with the arches, but this is a guess.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1691.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by MAPEDIT.1596

The same report of the user, already built there and handed over for the bake of 29 December
