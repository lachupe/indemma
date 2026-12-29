---
id: "MAPEDIT.1715"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "11135cdfe619920e073c0d3890f464f5"
requested_at: "2026-12-29T00:53:48Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "MAPEDIT.1589"
---

# MAPEDIT.1715 — place the ladder up on either northern building or eastern building. Just a normal ladder. ACTUALLY 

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
  "created_at": "2026-12-29T00:53:48Z",
  "description": "place the ladder up on either northern building or eastern building. Just a normal ladder. ACTUALLY the description states is it a huge, green VINE going up",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 300794,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 351.6,
      "looking_down_degrees": 37.2,
      "position": [
        3014.09,
        41.26,
        2532.78
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "11135cdfe619920e073c0d3890f464f5",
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
    "received_at": "2026-12-29T00:53:55.099Z"
  }
}
```

## What the picture shows

**View**
The camera stands at about (3014, 41, 2533), roughly 41 units up, looking almost due north (heading 351.6°) and tilted down about 37°. The viewed room is Chapman's Lane (map id 11578), which is also the current room. The player appears to be standing near the centre of the lane.

**What is drawn**
- **Ground:** pale grey-brown cobbled street and courtyard, with sandy patches. A low stone wall runs across the lower middle, and a dark grey boulder sits near the centre-left foreground.
- **Far north (ahead, top of view):** a large grey stone gatehouse with crenellated battlements, an arched gate and a long curtain wall running east to west. Dark brown pieces sit on top at the top centre.
- **Middle north (centre):** a two-storey stone building with a grey slate roof, a brown wooden door, and blue-shuttered windows. A small framed sign hangs beside the door.
- **West (left):** a two-storey stone building with a red tile roof and timber-framed windows, its gable facing the lane.
- **East (right):** a long, flat-roofed stone building with several windows, and a dark stone wall edge along the right side. Two dark chimney-like pieces sit on the roof further right.
- **Props:** a dark boulder in the middle-right of the courtyard and another in the lower left. No ladder is visible.
- **Figures:** none clearly visible. A small cyan ring marks the player's position near the centre.
- **UI:** the room name "Chapman's Lane #11578" and its description are shown top-left. The description says a huge, green vine climbs the wall beside the street.

**What looks wrong against the request**
- The request asks for a "normal ladder" on the northern or eastern building. The room description and the corrected request say the feature is a huge green vine going up the wall on the side of the street. The picture shows no ladder and no vine, so the ladder placement is wrong and should be a vine instead.
- The vine's location is not clearly visible. The description puts it on the street-side wall, probably the western or eastern lane wall, not on the northern building.

Also seen: none clearly identified beyond the missing vine.

**Likely target**
The captured room Chapman's Lane (11578) is almost certainly the target. Confidence is high for the room, moderate for the wall, since the vine is not visible in the picture and the description is the only source for it.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1715.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by MAPEDIT.1589

The same report of the user, already built there and handed over for the bake of 29 December
