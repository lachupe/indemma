---
id: "MAPEDIT.1375"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a279f96515937bb62ebdd3e0744fcbe0"
requested_at: "2026-12-08T20:48:26Z"
closed: "2026-12-18"
---

# MAPEDIT.1375 — there should be some side / blocker to the west. ROck or something

## Request and captured context

```json
{
  "context": {
    "current_room": "8554",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8554"
  },
  "created_at": "2026-12-08T20:48:26Z",
  "description": "there should be some side / blocker to the west. ROck or something",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 165268,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 350.4,
      "looking_down_degrees": 67.3,
      "position": [
        6850.21,
        80.74,
        170.24
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "a279f96515937bb62ebdd3e0744fcbe0",
  "rooms": [
    {
      "authored": {
        "centre": [
          454,
          -44.75
        ],
        "frame": "",
        "size": [
          1,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          454,
          -45,
          10.5230875015259
        ]
      },
      "key": "mume:631825",
      "map_id": "8554",
      "mmapper_cell": [
        456,
        -38,
        0
      ],
      "name": "Mountain Stream"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T20:48:33.180Z"
  }
}
```

## What the picture shows

**View:** The camera looks almost due north (heading 350.4°) and steeply down (67.3° below horizontal) from a high position. The viewed and current room is 8554, Mountain Stream. The player's position is not labelled in the picture.

**What is drawn:**
- **Centre and most of the frame:** a large murky green-grey water body (stream or pool) running east-west. Faint dashed white lines cross the water, probably room or path markers.
- **Water edges:** sandy, pale shorelines. The west end (left, about x 130–200, y 430–680) is a dark grey rock bank rising from the water.
- **North (top, near side):** a thatched wooden hut or shelter on a wooden platform/stairs, cut off at the top edge. Pale sand patches with whitish mist lie north-west of it.
- **North-west (upper left):** a large brown-tan boulder on the sand at the water's north edge, and a wooden corner structure at the far top-left corner.
- **East and north-east:** more boulders, including a large pale boulder with black patches at the right. Grassy rocky slopes rise behind them.
- **South (bottom):** grey stone slabs and rock at the lower corners, with a brown boulder near the bottom centre.
- **Thin pale lines:** rope- or path-like strands run across the sand and rock at top-left.

**What looks wrong against the request:** The request asks for a side or blocker to the west, such as rock. The west edge of the water does have a dark rock bank, but at the left edge of the frame the water runs straight out to the border, so the blocker looks low or shallow and may not form a wall. This is a judgement from a steep top-down view.

**Also seen:** dashed lines on the water look like overlay markers. Flat grey slabs appear at the bottom corners. The top-left wooden structure is cut off, so its connection to the room is unclear.

**Likely target:** Room 8554 "Mountain Stream" (map id 8554), its west wall or rock bank. Confidence in the room is high, because it is the viewed room. Confidence that the west rock is the intended piece is medium-low, because the picture shows a rock bank there but not clearly a missing blocker.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1375.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Needs verification 2026-12-11 (mapedit close pass)

Room 8554 Mountain Stream, west side: a hand rock side line (data/overlays/sides_hand.json, the gorge line of MAPEDIT.322 lists 8554 west) is on main. Take a picture of 8554 looking west.

## Answer 2026-12-17

The question: Landed and never pictured: is it right when you look at room 8554 in the game? (The user, 2026-12-16: "put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it".)

The user's words (tools/accept.py, 2026-12-17-2300.json):

> Close, this is done
