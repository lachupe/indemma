---
id: "MAPEDIT.1461"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "709df79b7b0dfa261cd81f372aeadfd9"
requested_at: "2026-12-17T21:23:03Z"
verification: {"visual": "All three hobbit house rooms are clean instances"}
topic_plan: "self"
fast_check: "place_by_hand.py check + test_specs_apply"
deep_check: "quick_gate --landing + bake + visual check"
landed: "4d0c9836cb13 2026-12-20"
implementers: ["agy-ca702afd"]
review: {"reviewer": "independent review for the acceptance page, 2026-12-24", "model": "claude-sonnet-5-6", "day": "2026-12-24", "sha": "95d38da78bdd", "verdict": "land", "remaining": "no test guards these hand rows", "source": "<storage>/verify-queue/review-accept-1224.md", "landed": "4d0c9836cb13 2026-12-20", "topic": {}, "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
asked_user: "2026-12-24 4d0c9836cb13 64cca09d92698c83 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1461 — When I enter the hobbits house, its all broken miniature inside. Make all three instances inside.

## Request and captured context

```json
{
  "context": {
    "current_room": "2430",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "2430"
  },
  "created_at": "2026-12-17T21:23:03Z",
  "description": "When I enter the hobbits house, its all broken miniature inside. Make all three instances inside.",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 37754,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 358.6,
      "looking_down_degrees": 51.1,
      "position": [
        2180.17,
        11.16,
        665.76
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "709df79b7b0dfa261cd81f372aeadfd9",
  "rooms": [
    {
      "authored": {
        "centre": [
          161,
          -61
        ],
        "frame": "space:small-street",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          162,
          -76,
          0.511630415916443
        ]
      },
      "key": "mume:9917856",
      "map_id": "2430",
      "mmapper_cell": [
        161,
        -61,
        0
      ],
      "name": "In a Small Hobbit Hole"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-17T21:23:09.609Z"
  }
}
```

## What the picture shows

**View:** The camera looks almost straight down, tilted about 51° from horizontal, with heading about 358.6° (north is up on the map). It is high above the scene. The viewed room is 2430, "In a Small Hobbit Hole". The player figure stands on open ground just outside the south-east corner of the enclosure, under a warm lamp glow.

**What is drawn:**
- **Ground:** flat dull brown-olive dirt, darker toward the edges, with scattered small dark tufts.
- **Enclosure:** a large rectangular wooden wall with plank panels, posts and cross-bracing. The north wall runs across the top, the west wall down the left side, the east wall down the right, and the south wall along the bottom. The interior is open, lighter ground with no floor, furniture or room detail.
- **Openings:** the south wall has a gap or walkway near its centre-right, and the north-east corner is partly open.
- **Detached piece:** a stepped wooden block sits alone on the far south-east, outside the wall line.
- **Props and outside items:** a small box or crate south of the wall. Pale stone pillars and blocks stand far to the north-west. Boulders, white rocks and yellow-green shrubs fill the north-east corner. Thin yellowish dotted lines run diagonally at the south-west and south-east.
- **Labels:** none visible.

**What looks wrong against the request:** The request says the hobbit hole interior is "all broken miniature", and this view shows that. The walls are at outdoor, fence-like scale and read as a free-standing palisade rather than an enclosed hole with rooms. The walls overlap at corners, and the stepped piece on the south-east sits apart from the wall. The request also asks for three instances, but only one room (2430) is captured, so the other two cannot be checked here.

**Also seen:** a gap in the south wall, a floating or detached stepped piece south-east, overlapping wall sections at the corners, and stone blocks far outside the enclosure.

**Likely target:** room 2430, "In a Small Hobbit Hole" (map id 2430). I am fairly confident (about 75%) because it is the only viewed room. The wall pieces are the most likely culprits, but I cannot tell from the picture alone which of the three instances the request means.

_Read at intake on 2026-12-17 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- All three rooms inside the hobbit house are placed as clean instances via place_by_hand.py.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1461.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture shows all three instances: 2430-player.png and 2430-overview.png show only room 2430, whose inside is now a clean room with paneled walls and a brick floor instead of the broken miniature, while rooms 2429 (Tembur's Quality Pet Store) and 2431 (A Comfortable Smial) are in no picture, so the second ask 'Make all three instances inside' is not answered.
Missing view: rooms 2429 (Tembur's Quality Pet Store) and 2431 (A Comfortable Smial), eye height inside each, and the north side of Small Street (rooms 2426/2427/2428) from street eye height showing all three hobbit-house instances
Capture plan: 308a250d37a7a7943367eb53205dbf6205861598a284bbf886f4528823a46a06

## Independent review 2026-12-24 · 95d38da78bdd · independent review for the acceptance page, 2026-12-24

- reviewer: independent review for the acceptance page, 2026-12-24
- model: claude-sonnet-5-6
- day: 2026-12-24
- sha: 95d38da78bdd
- verdict: land
- remaining: no test guards these hand rows
- source: <storage>/verify-queue/review-accept-1224.md
- recorded_by: 98eadd96-ad25-5797-8023-ee0843e66119

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
