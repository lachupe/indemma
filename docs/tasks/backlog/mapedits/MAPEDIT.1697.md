---
id: "MAPEDIT.1697"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e5977c77c14bd1287e99b1e7a9a173c5"
requested_at: "2026-12-29T00:37:20Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "MAPEDIT.1595"
---

# MAPEDIT.1697 — does not look good or correct

## Request and captured context

```json
{
  "context": {
    "current_room": "105228",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "105228"
  },
  "created_at": "2026-12-29T00:37:20Z",
  "description": "does not look good or correct",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 205176,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 280.6,
      "looking_down_degrees": 36.1,
      "position": [
        5879.87,
        12.6,
        -203.35
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "e5977c77c14bd1287e99b1e7a9a173c5",
  "rooms": [
    {
      "authored": {
        "centre": [
          396.75,
          -5.25
        ],
        "frame": "space:northern-entrance-of-the-last-homely-home",
        "size": [
          0.5,
          0.5
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          393,
          -22,
          1
        ]
      },
      "key": "mume:1211593",
      "map_id": "105228",
      "mmapper_cell": [
        397,
        0,
        0
      ],
      "name": "A High, White Bridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:37:27.099Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks west-northwest (heading 280.6°, north is up on the map), tilted about 36° down, from a high vantage point. The viewed room is A High, White Bridge (map id 105228), which is also the current room. The player's figure stands at the near end of the white bridge, so the view is over the player's shoulder.

**2. What is drawn:**
- **Ground:** Brown wooden planks run along the upper left, and grey cobblestones cover the lower centre and right. Green grass fills the right side beyond the walls.
- **Bridge:** A long, narrow, pale white structure runs from the bottom centre toward the far end. It has a flat top and raised edges. Its near end sits against a grey stone wall.
- **Railings:** Two olive-gold arched banisters cross over the wooden walkway. Small flowerboxes with greenery sit on them.
- **Walls:** Tall cream and beige walls with arched, blue-tinted windows stand on the right and far side. A grey stone wall stands behind the bridge's near end.
- **Props and figures:** A dark recessed box or pit sits on the cobblestones to the right of the bridge. A brown humanoid figure stands beside it, with a cyan ring under the feet, marking the player.
- **Foliage:** Large olive-green rounded trees fill the right foreground and the lower left edge.
- **Interface:** A bug-report box is open with the text "does not look good or correct".

**3. What looks wrong:**
- The white bridge looks like a flat slab. Its near end appears to run into or through the grey stone wall rather than meeting a clear opening (guess: the bridge's end geometry is clipping the wall).
- The banister arches look like they float over the wooden walkway, not joined to any visible support (guess).
- The dark recessed box on the cobbles looks like a pit or hole. It may not match the room's description (guess).
- Also seen: the bridge's far end fades into the walkway without a clear connection.

**4. Likely target:** A High, White Bridge (105228), most likely the bridge piece and its meeting with the wall. Confidence is moderate. The request is vague, so the exact fault is uncertain.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1697.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by MAPEDIT.1595

The same report of the user, already built there and handed over for the bake of 29 December
