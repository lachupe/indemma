---
id: "MAPEDIT.1711"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6bdbc62ddb6603807e8371ecef565691"
requested_at: "2026-12-29T00:51:10Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "MAPEDIT.1598"
---

# MAPEDIT.1711 — nothing blocks west now

## Request and captured context

```json
{
  "context": {
    "current_room": "11603",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11603"
  },
  "created_at": "2026-12-29T00:51:10Z",
  "description": "nothing blocks west now",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 206338,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 14.9,
      "looking_down_degrees": 43.3,
      "position": [
        3547.59,
        31.3,
        2251.73
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "6bdbc62ddb6603807e8371ecef565691",
  "rooms": [
    {
      "authored": {
        "centre": [
          248,
          -174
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
          248,
          -174,
          0.755774438381195
        ]
      },
      "key": "mume:15428556",
      "map_id": "11603",
      "mmapper_cell": [
        248,
        -174,
        0
      ],
      "name": "The North-South Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:51:16.964Z"
  }
}
```

## What the picture shows

**View:** The camera stands south-west of the gatehouse and looks roughly north (heading 14.9°, slightly east of north). It is high above the road, tilted down about 43°, so the road and the gate fill the lower and middle of the frame. The player stands in room 11603, The North-South Road, which is also the viewed room. The character is the small brown figure with a cyan ring at the centre-bottom, on the cobbles.

**What is drawn (relative to the viewed room):**
- **North (far, upper frame):** A large grey stone gatehouse with a tall arched opening and crenellated city walls running left and right. A dark green-blue moat or water channel lies beside the wall to the upper right. Town buildings with tiled roofs sit behind the wall on the upper left.
- **South (near, bottom):** Green grass and muddy patches, with bushes and rocks at the bottom edge.
- **East (right):** A grey-brown stone road curves from the centre toward the lower right, with grassy verges on both sides. A second, narrower road or path branches to the right.
- **West (left):** Cobbled ground leads from the road toward the left, but a low grey stone block or wall piece sits at the left-middle edge, beside the town buildings. The lower-left corner is dark, possibly a shadowed bank.
- **Ground and height:** The road is raised as a causeway above the surrounding grass and mud.

**What looks wrong against the request ("nothing blocks west now"):**
- The room header lists "Exits: north, east" and no west exit. The request implies a west exit should now be open and passable.
- The grey stone block at the left-middle edge, where the cobbles meet the town, looks like the obstacle the request refers to. It is a guess that it still blocks the west side.

**Also seen:** The road edge on the left ends abruptly against the stone block, and the cobbles seem to end without a clear west boundary.

**Likely target:** Room 11603, The North-South Road (map id 11603). Confidence is high that this is the room meant, since it is the only room captured and the current room. Confidence in the stone block being the west obstacle is moderate, and it is a guess.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1711.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by MAPEDIT.1598

The same report of the user, already built there and handed over for the bake of 29 December
