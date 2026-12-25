---
id: "MAPEDIT.1426"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0dffbaccde40f4dd406a733aa320c5ba"
requested_at: "2026-12-11T12:14:52Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1426 — this does not work north has to be at least about as high as this room. Or this room should be lower

## Request and captured context

```json
{
  "context": {
    "current_room": "5705",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5705"
  },
  "created_at": "2026-12-11T12:14:52Z",
  "description": "this does not work north has to be at least about as high as this room. Or this room should be lower and north still about as high as this room",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 117432,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 3.4,
      "looking_down_degrees": 40.3,
      "position": [
        4780.12,
        24.71,
        654.58
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "0dffbaccde40f4dd406a733aa320c5ba",
  "rooms": [
    {
      "authored": {
        "centre": [
          325,
          -75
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
          325,
          -75,
          2.5
        ]
      },
      "key": "mume:8937068",
      "map_id": "5705",
      "mmapper_cell": [
        325,
        -75,
        0
      ],
      "name": "Among the Ruins"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-11T12:14:58.917Z"
  }
}
```

## What the picture shows

**1. View:** The camera is almost exactly facing north (heading 3.4°) and looks down about 40° from a high position. The viewed and current room is Among the Ruins (map id 5705). The player's figure stands on its grass, roughly in the lower-centre of the picture.

**2. What is drawn:**
- **Viewed room (near, south of the image):** Mostly green grass ground with a darker dotted texture. Scattered dark stone slabs lie on it, one near the centre-bottom and one at right. There are grey stone blocks and boulders at the lower left and lower right. The player's figure, with a cyan selection ring, stands near the middle.
- **North (far, top of the image):** The ground rises into a raised green bank or mound across the top centre. A wooden signpost with a "Q" label sits on its crest, and a "W" label floats beside it. A row of dark stone slabs runs along the lower edge of this bank, at about the same height as the room the player stands in.
- **Upper left (further north):** A large round grey stone ruin, several storeys tall, sits on the north side of the bank and casts a tan earth edge at its base.
- **Right (east):** A sloped tan path or cut bank runs diagonally down from the top right to the lower right. Trees, boulders and a grey standing stone are on it.
- **Far background:** Trees, rocks, and grey hills.

**3. What looks wrong:** The north side of 5705 (the green bank carrying the Q sign and the slabs) sits visibly higher than the room the player stands in. This matches the request's complaint that north should be about as high as this room. The request says it should be either about as high, or this room should drop. Nothing in the picture shows which is intended.

Also seen: the tan earth faces at the ruin's base and along the right slope look like cut-away terrain, and the flat dark slabs sit loose on the grass.

**4. Likely pieces:** Room 5705 "Among the Ruins" (high confidence). The height step is probably on its north edge, at the raised bank beside the Q sign. Moderate confidence, since only one room was captured and no neighbouring room is identified.

_Read at intake on 2026-12-11 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1426.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Handoff

Branch temple/job-d-small (2026-12-11): question back with proof, no change; see <storage>/temple-deep-1211/job-d-notes.md (MAPEDIT.1426).

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1349 (A house's opening is levelled to its room's own floor, not to the ground room it stands on), and this ticket waits for it.

## Status 2026-12-23

Checked in the baked data of today: it looks met. height_fine: temple cell (325,-74) flat 7.1; 5705 6.1-9.0 (floor 7.15). FIX.1349 in bake. Guard tests/test_front_ground_room.py, tests/test_footprint_levels.py Owed: a picture after the next bake (look: ruins:5705:side:north).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
