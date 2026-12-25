---
id: "MAPEDIT.1390"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "17002a51030c46ed254d9a8eac26fda2"
requested_at: "2026-12-08T21:21:05Z"
landed: "62ba87491e16 2026-12-09"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1390 — again, broken ground under the huts. This time in an instance

## Request and captured context

```json
{
  "context": {
    "current_room": "13230",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13230"
  },
  "created_at": "2026-12-08T21:21:05Z",
  "description": "again, broken ground under the huts. This time in an instance",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 53596,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 1.6,
      "looking_down_degrees": 44,
      "position": [
        5003.22,
        79.6,
        2493.93
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "17002a51030c46ed254d9a8eac26fda2",
  "rooms": [
    {
      "authored": {
        "centre": [
          339,
          -186
        ],
        "frame": "space:dunlending-hut",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:dunlending-hut",
        "position": [
          339,
          -186,
          0
        ]
      },
      "key": "mume:404773",
      "map_id": "13230",
      "mmapper_cell": [
        339,
        -186,
        0
      ],
      "name": "Village Circle"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T21:21:16.488Z"
  }
}
```

## What the picture shows

**View:** The camera stands high above the compound, looking north (heading 1.6°) and tilted down 44°, with a 40° field of view. The viewed room is 13230 "Village Circle", which sits inside the walled compound. The compound is viewed from the south-west, so the courtyard is at the top right.

**What is drawn:**
- **Ground:** Flat grey-green terrain surrounds the walls. Inside, the main floor is tan sand. The huts stand on dark navy-slate patches that run out to the walls.
- **Walls:** A low, light-brown palisade or stone wall encloses the compound. There is a dark gate opening in the north wall, near the top centre.
- **Huts:** Six round, thatched, domed huts with stone bases. Two are upper-left (north-west), two sit mid-left, two are lower-centre (south), one is large on the right (east), and one small one is far upper-right (north-east).
- **North-east courtyard:** A walled, grey-green lawn with a cobbled path running up to it. It holds bushes, small barrels or sacks, and a small reddish structure.
- **Props:** A stone fire ring or well sits left of centre, a brown flat mat or slab lies centre-left, and a dark urn stands centre. Small figures or items are scattered.

**What looks wrong against the request:**
- The dark navy slabs under the huts look like ground or floor tiles that do not match the sand around them. Their edges are visible, so this is probably the broken ground the request describes. It should be the same ground as the rest of the instance, if the request means that.
- **Also seen:** A bright, untextured white slab sits at the courtyard's east edge, just right of the lawn. It looks like a grey or white placeholder piece.
- **Also seen:** The east wall has a step or offset near the lower-right corner, and the south-west corner of the wall does not line up.

**Likely target:** Room 13230 "Village Circle" (map id 13230), in the dunlending-hut space. I am fairly sure the request points at the dark ground under the huts. I am less sure whether it means this room or the whole instance, since only this one room was captured.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1390.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Acceptance 2026-12-17: broken

The user's words (tools/accept.py, 2026-12-17-2224-2.json):

> Still broken

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. FIX.1289 says the cause (cut-through cell) was cured by 881040ae51 of 12-18, after those words; in this bake Owed: a picture after the next bake (look: 13228:orbit:180:0.6:40 and 13230:orbit:0:0.7:40).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
