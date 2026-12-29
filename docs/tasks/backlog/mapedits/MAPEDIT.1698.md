---
id: "MAPEDIT.1698"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "bbd369352f2e1b44097925c52a214b9c"
requested_at: "2026-12-29T00:37:55Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "MAPEDIT.1595"
---

# MAPEDIT.1698 — and then the bridge leads in this room. Realign, relayout

## Request and captured context

```json
{
  "context": {
    "current_room": "105229",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "105229"
  },
  "created_at": "2026-12-29T00:37:55Z",
  "description": "and then the bridge leads in this room. Realign, relayout",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 252620,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 48.5,
      "looking_down_degrees": 33.8,
      "position": [
        5834.38,
        41.08,
        -176.48
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "bbd369352f2e1b44097925c52a214b9c",
  "rooms": [
    {
      "authored": {
        "centre": [
          397.25,
          -4.75
        ],
        "frame": "space:northern-entrance-of-the-last-homely-home",
        "size": [
          0.5,
          1.5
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
      "key": "mume:243347",
      "map_id": "105229",
      "mmapper_cell": [
        398,
        0,
        0
      ],
      "name": "The Curving Bridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:38:01.959Z"
  }
}
```

## What the picture shows

**View:** The camera looks north-east (heading 48.5°, between north and east), tilted about 34° down, with a 40° lens. It stands well above ground level, looking over the walled courtyard. The viewed and current room is The Curving Bridge (map id 105229).

**What is drawn:**
- **Centre:** A raised, flat stone platform with pale tiles, bordered by low dark-green hedge rows. A dark stone slab or bench sits on the left edge of it.
- **Lower centre:** A pale curved ramp or stair descends toward the bottom of the frame, next to a wall.
- **Left:** Brown wooden plank flooring, a tall beige wall with arched windows, and an arched wooden door at mid-left.
- **Far left and top:** Beige walls with arched windows, green-roofed timber-framed buildings, and trees.
- **Top centre:** A circular well or basin on a wooden deck, with an arched wooden door beside it.
- **Right:** A grey stone wall with arched windows and a wooden door, plus a grey stone stair running along the right side. Green grass lies beyond.
- **Props:** Large bushy trees at lower right and centre, and a dark box-like object near mid-right.

**What looks wrong against the request:**
- The request says the bridge leads in this room and asks for realignment. The room text describes a long bridge that curves left and right and descends northward. The picture shows a short, squarish raised platform with hedges, not a long curving span. The bridge section near the centre is the likely target, but I cannot confirm its exact shape.
- **Also seen:** Bushes and tree canopies overlap the wall at lower centre. The dark slab near mid-left looks like a floating or grey block.

**Likely target:** The Curving Bridge (105229), centre platform and its stair. Confidence is moderate, since only one room was captured and the platform's layout is hard to read.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1698.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by MAPEDIT.1595

The same report of the user, already built there and handed over for the bake of 29 December
