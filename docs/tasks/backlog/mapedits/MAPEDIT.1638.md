---
id: "MAPEDIT.1638"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Hardening"
request_id: "dfa533f80b1877afdda694435c98a851"
requested_at: "2026-12-29T14:06:17Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "In room 117076 every wall face the camera can see has its plaster; no face is missing"}
topic_plan: "self"
fast_check: "test_side_kits.py"
deep_check: "picture of the reported view on the new bake"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "a9085d8c5e98", "verdict": "land", "check": ["test_side_kits.py"], "remaining": "pictures after the next bake", "source": "storage/tmp/hardening/review-houses.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "hardening-swarm"]
stage: "handed-over"
branch: "fix/reports-houses-1229@a9085d8c5e986a14640922b90f912626c2f81319"
worktree: "mume3d-hs-walls"
assignment: {"session": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "name": "Hardening", "machine": "archalpha", "worktree": "mume3d-hs-walls", "branch": "fix/reports-houses-1229@a9085d8c5e986a14640922b90f912626c2f81319", "started": "2026-12-29T19:31:04Z"}
---

# MAPEDIT.1638 — Am i stil loading or is the house broken?

## Request and captured context

```json
{
  "context": {
    "current_room": "117076",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117076"
  },
  "created_at": "2026-12-29T14:06:17Z",
  "description": "Am i stil loading or is the house broken?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 176714,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 246.6,
      "looking_down_degrees": -13.7,
      "position": [
        3492,
        2.45,
        1232
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "dfa533f80b1877afdda694435c98a851",
  "rooms": [
    {
      "authored": {
        "centre": [
          244.25,
          -112
        ],
        "frame": "space:bree",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          244,
          -112,
          0.195652171969414
        ]
      },
      "key": "mume:4878120",
      "map_id": "117076",
      "mmapper_cell": [
        244,
        -112,
        0
      ],
      "name": "Old East Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T14:06:29.126Z"
  }
}
```

## What the picture shows

**View**

The camera stands at about 2.5 units high and looks west-southwest (heading 246.6°, between west and south), tilted about 14° downward with a 72° field of view. The viewed room is Old East Road (map id 117076), which is also the current room.

**What is drawn**

- **Ceiling and upper floor:** Dark timber beams and planks cover the upper half of the view, with a pale, speckled plaster or grey stone surface between them. The beams run across the frame in a lattice.
- **Walls:** Pale, grey-white plastered walls with dark timber framing (posts and cross-beams). Panels are mostly light grey, with some brown and black wood.
- **Windows:** Several small multi-pane windows sit in the walls, with blue-tinted glass in the middle distance.
- **Floor:** Pale grey and tan tiled or flagstone paving, with light patches from the windows.
- **Foreground:** A large dark wooden post stands at the right, close to the camera, with a stone base on the floor.
- **Props:** A dark wooden cabinet or chest sits against the left wall, and a small table or stand is in the far centre.
- **Outside, right edge:** A bare tree and a pale ground area are visible through an opening.
- **Overlay:** A "bug report" box holds the typed text, and the console shows "Disconnected" and "Automatic reboot" messages.

**What looks wrong against the request**

- **Old East Road should be an outdoor road**, described as "white sand with stones of marbled white and black" between houses. Instead the view shows an enclosed interior with a ceiling, timber-framed walls and tiled floor. This is the main issue: the room's geometry appears to be showing a house interior rather than the road.
- The ceiling beams and planks look like they float well above the camera and do not meet the walls cleanly, which suggests overlapping or misplaced house geometry.

**Also seen**

- The console reports the connection was closed and the character is offline. The client may still be loading.
- Some walls and beams appear to overlap.

**Likely target**

The request most likely points at room **Old East Road (117076)**, since it is the viewed and current room. I am fairly confident of this (about 80%). Whether the house geometry is actually misplaced or the client is still loading cannot be determined from the picture alone.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- In room 117076 every wall face the camera can see has its plaster; no face is missing

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1638.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-29

Hardening, from the picture (the machine reading above misses it): seen from the road, the timber frame of the house west of 117076 stands but its plaster fields are gone, with ragged edges, so you look through the wall at ceiling, floor and furniture. Not proven whether the fields had not loaded yet, were faded for the camera, or are missing in the model. The game showed 18 fps. Compare FIX.2247 (fading of house walls).

## Independent review 2026-12-29 · a9085d8c5e98 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: a9085d8c5e98
- verdict: land
- check: test_side_kits.py
- remaining: pictures after the next bake
- source: storage/tmp/hardening/review-houses.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40
