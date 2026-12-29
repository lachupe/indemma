---
id: "MAPEDIT.1677"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ce9ee2d97eee03a977213a7ca613fe09"
requested_at: "2026-12-29T00:00:26Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "FIX.2247"
---

# MAPEDIT.1677 — All this houses are treated as separate units, the roofs are hidden even for the nearest of them.

## Request and captured context

```json
{
  "context": {
    "current_room": "5093",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5093"
  },
  "created_at": "2026-12-29T00:00:26Z",
  "description": "All this houses are treated as separate units, the roofs are hidden even for the nearest of them.",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 129930,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 352.7,
      "looking_down_degrees": 40.7,
      "position": [
        3835.8,
        60.62,
        885.16
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "ce9ee2d97eee03a977213a7ca613fe09",
  "rooms": [
    {
      "authored": {
        "centre": [
          265,
          -86
        ],
        "frame": "space:the-old-castle-of-the-lone-lands",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-old-castle-of-the-lone-lands",
        "position": [
          265,
          -86,
          0
        ]
      },
      "key": "mume:1578808",
      "map_id": "5093",
      "mmapper_cell": [
        265,
        -86,
        0
      ],
      "name": "Banqueting Hall"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:00:33.132Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading about 353°, so north is up on the map), tilted about 41° down, at a high vantage. The viewed room is Banqueting Hall (map id 5093), but the camera's position is far east of its listed coordinates, so the view may not be centred on it. The player figure stands on dark brown ground near the middle of the picture, in a room of the central block.

**What is drawn:**
- **Ground:** dull brown, grassy-dirt terrain around all buildings.
- **Left block (west side of the view):** four flat, pale grey-brown slabs sit where roofs should be, at the same height as the wall tops.
- **Centre and right blocks:** stone walls with arched openings and dark brown roof or floor surfaces. The right-hand roofs look like flat brown planes.
- **Front (south, near the camera):** a long stone wall runs along the bottom, with a dark brown surface inside it and no clear roof.
- **Top (north, far):** a larger hall with a grey slate roof and a small spire. This roof renders correctly.
- **Props and figures:** a small figure with a warm glow near the centre, a few dark objects on the walls and ground.
- **Labels:** the 3D view shows no room labels. The minimap has "the Old Castle of the Lone...".

**What looks wrong against the request:**
- The flat grey roof slabs on the left block cover the top of each building. This matches the request's "roofs are hidden".
- The front-centre building shows its interior surface where the roof should be, so the nearest building has no visible roof.
- Stone wall seams run between the blocks, so the buildings read as separate units, as the request says.

**Also seen:** the flat roof plates look like floating or stand-in pieces, not sloped roofs. Several wall tops show gaps.

**Likely target:** The request is about the building cluster rather than one room. Banqueting Hall (5093) is the most likely reference because it is the viewed and current room. I am moderately sure of this, since the picture does not show the room's own roof clearly.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1677.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by FIX.2247

One cause: what stands between camera and player; the room is named in a note there
