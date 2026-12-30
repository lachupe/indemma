---
id: "MAPEDIT.1532"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0503e30e20135bbcd90050fc28328895"
requested_at: "2026-12-25T00:10:56Z"
track: "House kit"
verification: {"visual": "Rooms 117067, 117068, 120214 on one line with the stone arch bridge over the dike"}
topic_plan: "self"
fast_check: "bridge catalogue and hand-layout tests"
deep_check: "rented tests and shots"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
user_word: {"quote": "IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.", "day": "2026-12-30", "source": "the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0)", "recorded_by": "6f05406a-8f1e-50de-9ca7-a08a71901553"}
closed: "2026-12-30"
---

# MAPEDIT.1532 — Not exactly straight line here. And the bridge - didn't we say we will get rid of all the procedural

## Request and captured context

```json
{
  "context": {
    "current_room": "117067",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117067"
  },
  "created_at": "2026-12-25T00:10:56Z",
  "description": "Not exactly straight line here. And the bridge - didn't we say we will get rid of all the procedural bridges?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 202258,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 201.2,
      "looking_down_degrees": 32.9,
      "position": [
        3574.8,
        20.21,
        1207.13
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "0503e30e20135bbcd90050fc28328895",
  "rooms": [
    {
      "authored": {
        "centre": [
          248.75,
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
          249,
          -112,
          0
        ]
      },
      "key": "mume:15795121",
      "map_id": "117067",
      "mmapper_cell": [
        248,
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
    "received_at": "2026-12-25T00:11:14.379Z"
  }
}
```

## What the picture shows

**View:** The camera looks south-southwest (heading 201°) from a high oblique angle, tilted about 33° down. The viewed room is Old East Road (map id 117067), where the player stands on the road just south of the bridge, with the rubble pile beside them.

**What is drawn:**
- **Ground:** pale grey-green road surface, rough and flat, running from the foreground toward the bridge. Grass and grass-green patches lie to the right (east) and left (west).
- **Bridge:** a flat wooden plank deck with dark wooden rails on both sides, spanning from the near road edge toward the far side. It sits at ground level and looks like a separate raised slab rather than part of the road.
- **Water:** a narrow dark blue-grey strip runs diagonally on the left (west) of the bridge, close to the ground. It reads as a thin channel, not a wide ditch.
- **Walls and boundaries:** a grey dry-stone wall runs along the top and right edge of the view. A tall dark hedge stands in the upper left, and a wooden fence runs along the left edge.
- **Props and figures:** a brown rubble pile lies right of the road, a dark robed figure stands in the centre foreground with a cyan ring under it, and shrubs and bushes line the road edges.
- **Minimap (top right):** shows the Bree street layout with a yellow route line and a white position marker.

**What looks wrong against the request:**
- **Bridge:** the wooden bridge over the channel is the procedural bridge the request asks to remove. It should be gone, with the road running straight across instead.
- **Road line:** the road edges near the bridge look bent where they meet, which is probably the "not exactly straight line" complaint. This is a guess from the picture.

**Also seen:**
- The status panel lists "Missing: ditch", so the channel on the left is probably meant to be a ditch. Its shape is unclear.

**Likely target:** Old East Road (117067) is the only captured room and the viewed room. I am fairly sure the bridge is the fault and that it belongs to this room, though I cannot tell from the picture which exact piece of geometry it is.

_Read at intake on 2026-12-25 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The road 117067, the bridge 117068 and the approach 120214 share one centre line at x 248.75 where they meet: the deck, the road and the wheel track enter and leave on the same line, and the ground edges, hedge and fence no longer jump at the seams.
- No way changes in any of the six rooms (table below). The hedge and the dike keep their room west of x 248.5.
- 117068 shows a modelled stone humpback bridge (installed `br1219_stone_arch`: solid sides, low parapets, ends on whole ground) over the dike, not the plain plank mat.
- The one rule and the census of every bridge still built by code are written in the bridges file, with the room, the words, the builder, the fitting model and the reason for each one left.
- Every room the rule covers shows its installed model; the rest are listed with what is missing. 21954, 21966, 21969 and Moria are untouched.
- Cost near 117067 (draws, triangles, loads) is given before and after.
- Capture rooms: 117067, 117068, 120214, 8035, 8537, 12833

Before and after (frame space:bree, middle x,y; size width x depth in cells):

| Room | Before middle | Before size | After middle | After size | Ways (unchanged) |
|---|---|---|---|---|---|
| 117070 | 248.75,-111 | 0.5x1 | same | same | S 117067, E 117065 |
| 117067 | 248.75,-112 | 0.5x1 | same | same | N 117070, S 117068, E 117066 |
| 117066 | 249.25,-112 | 0.5x1 | same | same | W 117067, N 117065 |
| 117065 | 249.25,-111 | 0.5x1 | same | same | |
| 117068 | 248.5,-113 | 1.0x1 | 248.75,-113 | 0.5x1 | N 117067, S 120214 |
| 120214 | 248.125,-114 | 1.25x1 | 248.25,-114 | 1.5x1 | N 117068, W 120219 |

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1532.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## House kit 2026-12-25

Assigned to House kit. In work on fix/modelled-bridges-1532-1225, with a census of every bridge still built by code.

## House kit check 2026-12-30

Fix df8e6bfe16 is on main. Bridge 117068 is the modelled stone humpback, and test_bridge_road_line holds the road, the bridge and the approach on one line. No new picture.

## Closed by the user, 2026-12-30

> IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.

Source: the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0). Recorded by 6f05406a-8f1e-50de-9ca7-a08a71901553.
