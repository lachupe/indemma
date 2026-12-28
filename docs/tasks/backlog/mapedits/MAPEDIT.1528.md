---
id: "MAPEDIT.1528"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "fb016a5b669192d6a1a4e2e5db81e90e"
requested_at: "2026-12-23T23:14:18Z"
track: "House kit"
verification: {"scenario": "The 12 rooms show as one house with gate and hedge and all five ways work", "visual": "The house shows a timber beam ceiling"}
topic_plan: "self"
fast_check: "place_by_hand check and layout tests"
deep_check: "rented run with the instance smokes"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
landed: "2dd27ccbb032 2026-12-26"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# MAPEDIT.1528 — I think this whole place could be an instance and allow the surrounding zone to be more simplier con

## Request and captured context

```json
{
  "context": {
    "current_room": "3275",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3275"
  },
  "created_at": "2026-12-23T23:14:18Z",
  "description": "I think this whole place could be an instance and allow the surrounding zone to be more simplier connected. I mean this room 1n, 1u, 1s and what follows there",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 117944,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 357.7,
      "looking_down_degrees": 53.9,
      "position": [
        2786.02,
        50.89,
        957.2
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "fb016a5b669192d6a1a4e2e5db81e90e",
  "rooms": [
    {
      "authored": {
        "centre": [
          200,
          -93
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
          200,
          -93,
          1.23980975151062
        ]
      },
      "key": "mume:12112135",
      "map_id": "3275",
      "mmapper_cell": [
        177,
        -120,
        0
      ],
      "name": "The Threshold"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-24T20:36:59.573Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading 357.7°, essentially 0°) from high above and to the south, tilted about 54° down. It frames the viewed room, The Threshold (map id 3275, also the current room), which sits at the front of Tom Bombadil's house. The player's marker is near the bottom centre.

**What is drawn:**
- **Centre-top:** a large two-storey house with a steep dark slate roof, pale plaster and dark timber framing, and a central gable. It fills the upper middle of the picture.
- **Front of the house, centre:** a golden glowing line runs from the upper left, diagonally down toward the house front, and ends in a gold arrow pointing down at about the middle of the picture. This marks the glowing golden east exit and the house entrance.
- **Ground:** dark green grass with rain. Rain streaks run across the whole view.
- **Middle band, left and right of centre:** wooden fence rails, a grey stone block or well, and a dark stone pillar or small tower on the right.
- **Small white up-arrow** just above the player marker, at about the centre-right, which appears to stand for the up exit.
- **Player marker:** a small figure with a cyan ring at about (958, 685).
- **Bottom:** a large reddish-brown roof of another building, cut off by the frame.
- **Minimap (top right):** shows Tom's House, Withywindle and The Barrow-downs, with many gold exit lines.

**What looks wrong against the request:**
- The request is about the rooms reached by "1n, 1u, 1s" from The Threshold, meaning north, then up, then south. The picture shows only the exterior house front and the ground south of it, with no interior or room boundaries for those rooms. The north and up exits are not clearly drawn.
- The gold exit arrows are very long diagonal lines that run across the scene and the minimap. Those read as exit links, not walkable floor.
- Also seen: the small up-arrow floats on the ground instead of attaching to a staircase or room.

**Likely target:** The Threshold (map id 3275), high confidence. The rooms beyond its north, up and south exits are not in the captured context, so I cannot name or identify them. The house interior or the room above is the most likely area the "1u" step refers to (guess).

_Read at intake on 2026-12-25 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The 12 rooms (3275, 17336, 3304, 3273, 3274, 17333, 17334, 17338, 17337, 17339, 17340, 17341) are one instance.
- Outside, one thing stands at its spot: the house with a low hedge or fence and the garden gate towards 3268; no second house, no stair icon, no lone archway.
- All five ways work as today: 3268 south (the gate), 3276 east, 3303 east, 3300 north, and 3204 south, which stays one-way.
- The ground outside has fewer long or bent ways, none longer than today.
- No stone-tile ceiling in the house: timber beams.

Capture rooms: 3268, 3276, 3274, 3275, 17333, 17338

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1528.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## House kit 2026-12-25

Assigned to House kit. Waits for one answer of the user: does the flower garden (3273, 3274, 17333, 17334) belong to the instance?

## The user's answer, 25 Dec 2026

Asked: should the flower garden go inside with the house (rooms 3273, 3274, 17333, 17334)? The user: "Yes". So Tom Bombadil's house, stall and flower garden become one instance; the ways out are the garden gate north to the bean field path 3268, the creek 3276 west and the hunting places 3303 and 3300. The surrounding zone is then joined more simply, as the ticket asks.

## Block 3298 to 3303 moves one cell north, before and after (25 Dec 2026)

MAPEDIT.1451 asked for 1940 and its room up (3233); the hunting places only went along. Replaced through the tool's own supersede way (spec mapedit-20261225-tom-block, naming MAPEDIT.1528). 1940, 3233, 3295, 3296 and every other 1451 room are unchanged. 3298 stretches over two cells so that its way west to 3296 still meets.

| Way | Before | After |
|---|---|---|
| 3300 east to 17381 | diagonal, does not meet | straight, meets |
| 3301 east to 17381 | dx 1, dy 2 | dx 1, dy 1 |
| 3302 north to 3276 | dx 2, dy 2 | dx 2, dy 1 |
| 3302 west to 3277 | dx 3, dy 2 | dx 3, dy 1 |
| 3298 west to 3296 | meets | meets |
| ways inside the block | meet | meet |

The house now stands on half-width rooms (0.5 x 1) over 17336, 3275 and 3304; the stair 3275 up to 17338 meets. The five ways in from the zone stay portals between frames and are the only lines `check` still lists.

## Garden gate, lot and smoke (25 Dec 2026)

Correction: stating the door look `fence` alone did not draw the gate, because a way with a model of its own is drawn by the model and the game hangs its leaf on the inside face only. The way in at 3268 south keeps the house model and states the room's door look `fence`, and a new general rule (portal_look.fence_gate, WaySides.model_of) makes a stated `fence` look on such a way draw a post-and-rail fence with a timber field gate on the outside face, a real way door that opens and shuts and takes hover, click and the label, with the house standing behind it. No other look and no unstated look is touched (the one stated fence look in all data is this one). The fence of boundaries south runs along 3268 and 3267, so it closes between the lot's two corners and the gate never stands alone. A test on the way's baked outcome and a game smoke (house_garden_gate_smoke) check it. The lot is two cells wide and three deep, with no outside room in it; the test reads the space's front and portals and every map room with a cell in the lot, and asserts that. Space number 1840. Chimney smoke: no house model draws any, nothing in the game makes it, so it is out of scope here and not invented.

## The gated house leaves no side open and stands behind the gap (25 Dec 2026)

Two faults found by the reviewer, both cured in bake/planes/building_fronts.py. First, beyond() gave a front for a gated way, so the side pass left 3268 south open with no fence and no posts; now it gives none for a gated way (as for a course gate) and the fence runs from the gate to both corners. Second, the gated house stood with gap 0 on the fence line and its wall filled the gate opening; a gated front now takes the course gate's gap (5.0, then 6.0 and 8.0) like a course front. Tests: one through compose (fence corner to corner, left and right runs above 0), two on the front (no side front, gap at least 5.0); all three fail on the earlier code. The rented smoke on the made-up map bakes neither side pieces nor front rows, so the posts beside the leaf and the gap are proved in these Python tests only; the real lot at [2,3] (house 12.5 by 12.5 in a lot 56 deep) is read, not baked. Other portals changed: 0 (the one stated fence look is 3268 south).

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
