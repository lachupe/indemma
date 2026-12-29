---
id: "MAPEDIT.1708"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c95825a3b8abdc22d54540c311c61c88"
requested_at: "2026-12-29T00:49:22Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "MAPEDIT.1589"
---

# MAPEDIT.1708 — exit S needs a bit more love. Some stair or so

## Request and captured context

```json
{
  "context": {
    "current_room": "11578",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11578"
  },
  "created_at": "2026-12-29T00:49:22Z",
  "description": "exit S needs a bit more love. Some stair or so",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 220938,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 356.9,
      "looking_down_degrees": 22.1,
      "position": [
        3012.54,
        35.23,
        2565.08
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "c95825a3b8abdc22d54540c311c61c88",
  "rooms": [
    {
      "authored": {
        "centre": [
          214,
          -190
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          214,
          -190,
          0
        ]
      },
      "key": "mume:7308041",
      "map_id": "11578",
      "mmapper_cell": [
        219,
        -198,
        0
      ],
      "name": "Chapman's Lane"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:49:32.020Z"
  }
}
```

## What the picture shows

1. **View:** The camera stands south of the room and looks north (heading about 357°, so north is up on the map). It is raised about 35 units and tilted down about 22°. The viewed room is Chapman's Lane (map id 11578), and the player is in it. The client's status bar confirms this.

2. **What is drawn:**
   - **Ground:** Pale grey-beige cobbles cover most of the scene. Brown dirt patches sit in the courtyard.
   - **Centre:** A two-storey stone building with a brown double door and blue-framed windows. Its left side is a low stone wall, and a small grey figure stands in the courtyard. A dark rock or bush sits beside the building.
   - **Near (south) side:** Low stone walls run across the courtyard with a gap between them. Beyond that, a large dark brown tiled roof and a stone building with dark windows fill the foreground. A water strip with a stone edge runs along the bottom left.
   - **Far (north) side:** A stone gatehouse with an arched opening and a crenellated tower, plus long walls, and a red-roofed house to the left.
   - **Markers:** A small upward arrow sits on the cobbles near the courtyard, and a small downward arrow sits over the water at the bottom left. Both look like 3D exit or direction markers.

3. **What looks wrong against the request:** The request asks for the south exit to get a stair or similar. Near the south side of the viewed room, the gap between the low walls is plain cobbled ground with no step, ramp, or stair. The up arrow in the courtyard is a separate marker, not a stair for the south exit.
   - **Also seen:** The two arrow markers are floating glyphs. A grey wall slab sits to the right of the south gap. The foreground roof overlaps the lane edge.

4. **Likely target:** Chapman's Lane, map id 11578 (high confidence, since it is the viewed room). The south exit area is the courtyard gap in the low walls nearest the viewer (moderate confidence, because the exit's exact cell is not in the context).

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1708.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by MAPEDIT.1589

The same report of the user, already built there and handed over for the bake of 29 December
