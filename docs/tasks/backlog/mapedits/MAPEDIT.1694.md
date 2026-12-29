---
id: "MAPEDIT.1694"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "57aa6418d8f47696e5236c801f6f3e24"
requested_at: "2026-12-29T00:25:28Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "MAPEDIT.1594"
---

# MAPEDIT.1694 — west here is also broken

## Request and captured context

```json
{
  "context": {
    "current_room": "8020",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8020"
  },
  "created_at": "2026-12-29T00:25:28Z",
  "description": "west here is also broken",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 220856,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 305.4,
      "looking_down_degrees": 19.5,
      "position": [
        5985.77,
        7.33,
        -93.65
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "57aa6418d8f47696e5236c801f6f3e24",
  "rooms": [
    {
      "authored": {
        "centre": [
          398,
          -26.75
        ],
        "frame": "space:rivendell-2",
        "size": [
          1,
          3.5
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          398,
          -27,
          -1.93206524848938
        ]
      },
      "key": "mume:14818248",
      "map_id": "8020",
      "mmapper_cell": [
        403,
        -26,
        0
      ],
      "name": "Vineyards"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:25:34.876Z"
  }
}
```

## What the picture shows

**View**
The camera stands high above the Vineyards (room 8020), looking northwest (heading about 305°, so north-west is ahead and west is to the left). It looks down at about 19.5°, with a 40° field of view. The viewed room is the one the camera is centred on. The player's own position is not clearly shown.

**What is drawn**
- **Ground:** Mostly olive-green grass on the lower and middle parts. Brown earth shows in the cut terraces. Striped vineyard rows run up the slope in the upper middle, toward the far ridge.
- **Terrace cuts:** A row of dark brown earthen steps runs across the middle-right, like a retaining bank between terraces.
- **Walls:** Pale grey-white stone walls with arched, blue-tinted windows. One long wall runs along the right-middle. Another, closer and cream-coloured, stands bottom-right.
- **Buildings:** A cottage with a steep green-grey roof sits on the left-centre, with a wooden arched door and windows. Further left and far back are more green-roofed buildings, plus a long pale building along the top edge.
- **Figures:** Several small dark figures stand on the grass and near the wall at right-centre, and one stands in the middle.
- **Labels:** The minimap (top right) shows the Vineyards entry with yellow exit links. A bottom-centre message confirms the mapedit request was sent.

**What looks wrong against the request**
The request says "west here is also broken". The room's exit list shows **[west]** in brackets, which may mean the west exit is unconfirmed or blocked. I cannot see the west link clearly in the 3D view. Where the west side should be (left of the view), the cottage and walls seem to sit close together. That is a guess, not something I can confirm.

Also seen: the lower-right cream wall and roofs overlap the camera's near edge; the terrace cuts look like sharp, hard-edged steps.

**Likely target**
Room **Vineyards, map id 8020** (key mume:14818248), the viewed and current room, with the west exit as the probable subject. Confidence: moderate for the room, low for the exact wall or piece at fault.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1694.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by MAPEDIT.1594

The same report of the user, already built there and handed over for the bake of 29 December
