---
id: "MAPEDIT.1688"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "477753fab9919cac913f8b3db6432217"
requested_at: "2026-12-29T00:20:26Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "MAPEDIT.1594"
---

# MAPEDIT.1688 — this part lacks support below

## Request and captured context

```json
{
  "context": {
    "current_room": "18145",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "18145"
  },
  "created_at": "2026-12-29T00:20:26Z",
  "description": "this part lacks support below",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 243802,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 285.9,
      "looking_down_degrees": 14.3,
      "position": [
        5949.89,
        -3.63,
        -70.74
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "477753fab9919cac913f8b3db6432217",
  "rooms": [
    {
      "authored": {
        "centre": [
          396,
          -30
        ],
        "frame": "space:rivendell-2",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          396,
          -30,
          -1
        ]
      },
      "key": "mume:1861363",
      "map_id": "18145",
      "mmapper_cell": [
        400,
        -16,
        0
      ],
      "name": "Balcony over the River"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:20:33.049Z"
  }
}
```

## What the picture shows

**View:** The camera looks west-northwest (heading about 286°, between west and north), tilted about 14° down, at a moderate height above the balcony. The viewed room is Balcony over the River (map id 18145), which is also the current room. Its exits are north and west.

**What is drawn:**
- **Ground:** A broad flat walkway of pale tan or beige flagstone fills the lower right foreground. A brown dirt or grass slope lies below the balcony edge in the centre. Green grass and a grey-green bank with rocks sit at the left.
- **Walls:** A tall grey wall face with vertical seams runs along the balcony's south edge, from the centre to the right-centre. Two thin white vertical seams mark its panels. Beside it, at the right, a cream stone wall rises to the balcony level.
- **Buildings:** A long cream or white arcaded building with arched windows and a parapet runs along the top of the picture. A green-roofed building sits behind it.
- **Props and figures:** A single figure in a brown robe stands on the mid-distance walkway near the centre. Potted plants hang from the building, and a boat and small trees sit on the river at the far left.
- **Water:** The river is visible at the far left, behind the grassy bank.
- **Odd shapes:** Two dark brown wedges sit on the ground, one low centre-left and one at the right.

**What looks wrong against the request ("this part lacks support below"):**
- The balcony floor section over the grey wall, between the two white seams in the centre, has no visible pier, column or buttress under it. The wall face ends above sloped brown ground, so the overhang looks unsupported.
- Also seen: the dark wedge shapes at the centre-left and right look like floating or sunken geometry. The grey wall slab may also be an overlapping or unfinished wall piece.

**Likely target:** Balcony over the River (18145), the overhanging centre section of its floor. I am fairly sure of the room, since it is the viewed room and the picture matches its description. I am less sure which exact piece is meant. The overhang over the grey wall is my best guess.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1688.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by MAPEDIT.1594

The same report of the user, already built there and handed over for the bake of 29 December
