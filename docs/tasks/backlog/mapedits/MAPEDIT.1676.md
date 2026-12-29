---
id: "MAPEDIT.1676"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f82ae37794a027fbb169912504342b7a"
requested_at: "2026-12-28T23:59:23Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "FIX.2248"
---

# MAPEDIT.1676 — We need better kit for towers? This is just some hanging floors, there is no building around

## Request and captured context

```json
{
  "context": {
    "current_room": "5046",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5046"
  },
  "created_at": "2026-12-28T23:59:23Z",
  "description": "We need better kit for towers? This is just some hanging floors, there is no building around",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 161112,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 73.7,
      "looking_down_degrees": 14.3,
      "position": [
        3773.31,
        18.73,
        765.1
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "f82ae37794a027fbb169912504342b7a",
  "rooms": [
    {
      "authored": {
        "centre": [
          265,
          -82
        ],
        "frame": "space:the-old-castle-of-the-lone-lands",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:the-old-castle-of-the-lone-lands",
        "position": [
          265,
          -82,
          1
        ]
      },
      "key": "mume:2997092",
      "map_id": "5046",
      "mmapper_cell": [
        264,
        -82,
        0
      ],
      "name": "On the Castle Walls"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-28T23:59:29.808Z"
  }
}
```

## What the picture shows

**View:** The camera stands high above and behind the courtyard, looking east-northeast (heading about 74°, from the given 73.7°), tilted down about 14°, with a 40° field of view. The viewed room is 5046, "On the Castle Walls". The player figure stands in the middle of it, so the player is in this room.

**What is drawn:**
- **Ground:** Flat, pale grey-brown paving covers the courtyard floor, bordered by a low, rough stone wall. Beyond the walls is an open grass and sky horizon with no terrain or buildings.
- **Walls:** Waist-high, irregular grey stone walls run around the courtyard edge. A low wall crosses the foreground.
- **Central building:** A large, dark grey hipped roof with a tall stone chimney sits over the courtyard, to the north-east of the player. Its walls are missing below the eaves, so the roof appears to hover over the paving.
- **Left (north-west):** A dark grey upright slab stands near the wall edge.
- **Right (south-east):** A stone building with a sloped roof and a round stone fountain sit on the right side. Pavement continues to the edge.
- **Figures:** One brown humanoid figure, the player, stands on a cyan ring in the courtyard.
- **Labels:** No 3D labels are shown.

**What looks wrong against the request:**
- The central roof and chimney have no supporting walls or tower body beneath them. This is the "hanging floor" the report describes. The room text says "up" leads to steps into the remaining tower, so the tower body should be present at this position, not absent.
- The courtyard paving reaches the drop edges with no ground or walls beneath it, so the floor looks cantilevered.
- The dark grey slab on the left (north-west) looks like an unfinished or placeholder block.

**Also seen:** Wall segments on the left end abruptly, and a rectangular grey patch sits at the wall base near the front.

**Likely target:** Room 5046 "On the Castle Walls" and the missing tower body above it, which the room's "up" exit leads to. I am fairly confident (about 75%) about room 5046. I am less sure whether the tower is a separate room not captured here.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1676.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by FIX.2248

Towers drawn as hanging floors is that ticket's subject; the room is named in it
