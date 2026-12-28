---
id: "MAPEDIT.1529"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a55a7207398da2e47c12162815f3121a"
requested_at: "2026-12-24T23:24:14Z"
verification: {"visual": "Cave mouth of 111412's west exit stands inside 111412 and no tearing shows under it; whole room inspected"}
topic_plan: "self"
fast_check: "place_by_hand check of the spec"
deep_check: "landing gate"
implementers: ["945cc9a8-eb81-5f35-9327-70f9596533ec"]
landed: "07a4683684f8 2026-12-25"
review: {"reviewer": "verify-reviewer-1225", "model": "sonnet", "day": "2026-12-25", "sha": "d7c0702575", "verdict": "land", "remaining": "bake; picture 111412", "source": "<storage>/verify-queue/review-mapedit-1225.md", "topic": {}, "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec", "landed": "07a4683684f8 2026-12-25"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# MAPEDIT.1529 — Is this tearing or some water? under the cave. The cave could be in the room I stand in and avoid th

## Request and captured context

```json
{
  "context": {
    "current_room": "111412",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111412"
  },
  "created_at": "2026-12-24T23:24:14Z",
  "description": "Is this tearing or some water? under the cave. The cave could be in the room I stand in and avoid this tearing",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 145850,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 94.7,
      "looking_down_degrees": 35,
      "position": [
        9131.54,
        83.07,
        636.09
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "a55a7207398da2e47c12162815f3121a",
  "rooms": [
    {
      "authored": {
        "centre": [
          602,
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
          602,
          -75,
          5.02717399597168
        ]
      },
      "key": "mume:9571470",
      "map_id": "111412",
      "mmapper_cell": [
        602,
        -77,
        0
      ],
      "name": "Burned, Blackened Glade"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-24T23:24:25.586Z"
  }
}
```

## What the picture shows

**View:** The camera stands high, about 35° below horizontal, looking east (heading 94.7°). The viewed room is Burned, Blackened Glade (map id 111412), the room the player stands in. Screen left is roughly north and screen right is roughly south. Screen bottom is nearer the camera, so it lies toward the west.

**What is drawn:**
- **Centre, mid-ground:** a dark, charred rock mass with a rounded, cave-like dark opening, rising from pale tan ground. Some stones lie at its base.
- **Below the rock (nearer, west):** a dark blue-grey pool of water, with dark rocks and a pale stone slab at its edges.
- **Between the rock and the pool:** a dark, narrow seam in the ground. This is the thing the request asks about; it reads as a split or tear rather than a shoreline.
- **Surroundings:** dense dark green and charred trees on all sides, sloping pale brown hills, a grey cliff face to the left. A small figure stands near the upper centre.
- **Labels:** a "Tree" hover label at lower right. The room text says the drawn props are a fallen tree with roots pointing up and a cave mouth to the west.

**What looks wrong against the request:**
- The request says the cave should be in the room the player stands in and that the tearing should be avoided. The room text places the cave mouth on the west exit, so the cave appears to belong to the neighbouring side rather than the room's centre. The request's intent is that the cave be in room 111412.
- The dark seam between the rock and the pool is the likely "tearing." It should probably be solid ground or the water's edge, depending on what it turns out to be.

**Also seen:** the pool's edge looks abrupt and possibly sunken relative to the ground. The white stone slab at lower left looks like a floating grey piece.

**Candidates:** Burned, Blackened Glade (111412), most likely, with high confidence because it is the viewed and current room. The west cave-mouth geometry is a guess. The water pool and tearing location are inferred from the picture, and I am moderately sure of them.

_Read at intake on 2026-12-25 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The cave mouth of 111412's west exit stands wholly inside 111412, its rock no longer over the west side of the room.
- The exit stays west to 111413; no room moves or changes size.
- No tearing shows under the cave, judged on the whole room after a bake.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1529.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-25 · d7c0702575 · verify-reviewer-1225

- reviewer: verify-reviewer-1225
- model: sonnet
- day: 2026-12-25
- sha: d7c0702575
- verdict: land
- remaining: bake; picture 111412
- source: <storage>/verify-queue/review-mapedit-1225.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
