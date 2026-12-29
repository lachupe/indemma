---
id: "MAPEDIT.1736"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "70bcf13a4c7d16c5de90a4cf7b2fc1f9"
requested_at: "2026-12-29T01:12:57Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "FIX.2247"
---

# MAPEDIT.1736 — but this wall goes away completely

## Request and captured context

```json
{
  "context": {
    "current_room": "3864",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3864"
  },
  "created_at": "2026-12-29T01:12:57Z",
  "description": "but this wall goes away completely",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 188560,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 9.9,
      "looking_down_degrees": 28.9,
      "position": [
        3080.24,
        25.58,
        -310.66
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "70bcf13a4c7d16c5de90a4cf7b2fc1f9",
  "rooms": [
    {
      "authored": {
        "centre": [
          219,
          -13
        ],
        "frame": "space:fornost-erain",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          219,
          -13,
          0
        ]
      },
      "key": "mume:13687411",
      "map_id": "3864",
      "mmapper_cell": [
        219,
        -14,
        0
      ],
      "name": "The Soldiers Quarters"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T01:13:04.291Z"
  }
}
```

## What the picture shows

**View:** The camera stands south-east of the room, looking north-north-east (heading about 10° from north, slightly toward east), tilted down about 29° and raised roughly 26 units. The viewed and current room is The Soldiers Quarters (map id 3864), a room with exits north, east and west.

**What is drawn:**
- **Ground:** Brown wooden plank floor fills the room. Green grass lies beyond the south and east edges.
- **Far (north):** A dark wooden door sits centrally in the north wall. Beyond it, a large grey stone block fills the upper half of the picture, with a red-roofed building above.
- **Left (west):** A beige stone wall with a crenellated top. A grey stone statue or fountain stands outside it.
- **Right (east):** A tall stone wall with a dark recessed window or opening near the top. Wooden tables and chairs are arranged along the inner side.
- **Near (south):** Two stone pillars with stepped bases stand at the front edge. A low stone wall with a sloped top runs between them, close to the foreground.
- **Props and figures:** Several black chairs scattered across the floor. The player's figure stands near the centre with a teal ring beneath it.
- **Overlay:** A minimap sits top right. A chat box in the lower centre holds a bug report: "but this wall goes away completely".

**What looks wrong against the request:**
- The request says a wall should vanish completely. The most likely candidate is the low stone wall between the two foreground pillars, which appears to remain partly standing. It should be removed in full.
- **Also seen:** The large grey slab in the upper middle appears to float over the room's north side, and it overlaps the far wall and door. The thick grey block on the right foreground also looks oversized relative to the room.

**Likely target:** The room The Soldiers Quarters (3864). I am fairly confident about the room. I am only moderately confident the wall is the south-side low wall between the pillars, since the picture does not show clearly which segment the report means. The right-hand tall wall is an alternative guess.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1736.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by FIX.2247

One cause: what stands between camera and player; the room is named in a note there
