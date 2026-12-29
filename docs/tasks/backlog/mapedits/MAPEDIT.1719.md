---
id: "MAPEDIT.1719"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ac74b0cd83a29ae325160c650a886966"
requested_at: "2026-12-29T01:00:35Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "MAPEDIT.1590"
---

# MAPEDIT.1719 — i just realized, that this is not a bridge over the river. Its planks on the mud, crossing muddy str

## Request and captured context

```json
{
  "context": {
    "current_room": "11526",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11526"
  },
  "created_at": "2026-12-29T01:00:35Z",
  "description": "i just realized, that this is not a bridge over the river. Its planks on the mud, crossing muddy street section. And I have no idea where the river goes",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 251510,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 2.7,
      "looking_down_degrees": 38.1,
      "position": [
        3037.79,
        37.92,
        2551.41
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "ac74b0cd83a29ae325160c650a886966",
  "rooms": [
    {
      "authored": {
        "centre": [
          216,
          -191.5
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          2
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          216,
          -192,
          0
        ]
      },
      "key": "mume:1395213",
      "map_id": "11526",
      "mmapper_cell": [
        216,
        -192,
        0
      ],
      "name": "A Small Bridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T01:00:41.843Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks roughly north (heading 2.7°) and tilts about 38° down, at a height of about 38 units. It stands over the viewed room, **A Small Bridge (map id 11526)**, where the player stands at the centre-bottom of the frame. The tooltip reads "Bridge (model:mud_boardwalk), running north-south".

**2. What is drawn:**
- **Centre:** A long wooden boardwalk of pale brown planks runs from the bottom of the frame to the top, north-south, with the player's figure on it near the lower middle.
- **Beside the boardwalk:** Grey-beige cobbled or paved ground lies on the left (west) and right (east) for most of the frame.
- **Lower middle and lower right:** Flat teal-green patches, like water, sit on both sides of the boardwalk near the bottom. Near the bottom-left, a flat grey slab lies at the edge of the teal area.
- **Background:** Tall stone buildings with brown roofs and windows line the sides. A low stone wall runs along the left edge. Near the top-left, a dark cylindrical prop sits on the paving.
- **Overlay text:** The room description says the planks lie on a muddy street section, with north toward Old Tower Street, south into Black Moon Street, and a footprint track east through the mud. The exits are listed as north, east, south, unknown.

**3. What looks wrong against the request:**
- **Teal water patches, bottom centre and bottom right, flanking the boardwalk:** The request says this is mud, not a river. These patches should be brown mud (muddy street surface), not water. They are probably the source of the "river" appearance.
- **Boardwalk:** The request says the planks rest on mud. The boardwalk appears to sit above a water-coloured surface, not mud, so the surface beneath it is wrong.
- **Also seen:** A flat grey slab near the bottom-left edge of the frame looks like a stray piece of ground. A dark cylinder near the top-left may be a stray prop. The description's east exit (footprint track through mud) has no visible path in the frame.

**4. Likely target:** Room **A Small Bridge (11526)**, with the teal floor patches beside the boardwalk as the specific pieces. Confidence is high for the room (it is the only captured room and the viewed one). Confidence is moderate that the teal patches are the river-like water the request means; it is a guess that they are meant to be mud.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1719.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by MAPEDIT.1590

The same report of the user, already built there and handed over for the bake of 29 December
