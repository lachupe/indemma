---
id: "MAPEDIT.1424"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9da4e0204ca5ec3bce5c8364aeaf3343"
requested_at: "2026-12-10T21:49:31Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1424 — mossdoor is flying, it has to be below, closing the entrance to the cave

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
  "created_at": "2026-12-10T21:49:31Z",
  "description": "mossdoor is flying, it has to be below, closing the entrance to the cave",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 97562,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 297,
      "looking_down_degrees": 11.2,
      "position": [
        4870.28,
        28.43,
        685.51
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "9da4e0204ca5ec3bce5c8364aeaf3343",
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
          1.82744562625885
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
    "received_at": "2026-12-10T21:49:37.939Z"
  }
}
```

## What the picture shows

**View:** The camera looks west-northwest (heading 297, north is up on the map), tilted down about 11 degrees, at a height of about 28 units. The viewed room is 5705 "Among the Ruins" (display position 325, -75). The player's own room is also 5705, so the player is probably standing near the cave entrance, though the picture does not confirm this.

**What is drawn:**
- **Centre-right, near side:** A rocky hillock with a dark cave mouth, an arched opening in a grey-brown rock face. Its mouth faces toward the viewer.
- **Above the cave, on the hillock top:** A tall dark arched door or slab stands on a grassy ledge. It sits above and slightly left of the cave opening, not inside it.
- **Right of the cave:** A dark-roofed hut or small building, with a low stone wall and a few small figures.
- **Left and far:** Green grass with sandy-tan patches, round-canopied trees and dark conifers, a blue river or pond running through the middle distance, and rocky mounds and boulders.
- **Far background:** Dark, rounded hills and a flat green plain under a pale sky.
- **Labels:** "Bree Weathertop" and "Fornost" (small, far left and centre) and "The Lost Trail" (larger, left of centre).

**What looks wrong against the request:**
- The request says mossdoor is flying and should be below, closing the cave entrance. In the picture, the dark arched door sits on the ledge above the cave mouth, not on the ground in front of it. It appears to float above the hillock and does not close the opening. It should sit on the ground across the cave mouth.

**Also seen:** The door's base does not appear to touch the rock, so it reads as floating. Nothing else clearly broken is visible.

**Likely target:** The dark arched door above the cave mouth in room 5705 "Among the Ruins" (map id 5705). I am fairly confident about the cave and door. I cannot confirm the mossdoor's own id, since it is not in the context, and the camera position does not match the room's display frame, so the exact location is a guess.

_Read at intake on 2026-12-10 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1424.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Root cause (2026-12-10)

A drawing fault: FIX.1061 (branch fix/temple-doors-1210): the side row's window of 5706 west stood at the side's middle, not at the hand's place where FIX.555 stands the mouth, so the leaf stood on the ridge top. Close this map edit when FIX.1061 is verified on 5705/5706.

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. FIX.1061 done; 5706 west portal in cliff_face course Owed: a picture after the next bake (capture pose from list-A.tsv).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
