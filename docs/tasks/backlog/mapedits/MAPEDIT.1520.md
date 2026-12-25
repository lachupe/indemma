---
id: "MAPEDIT.1520"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c3fa147b3b22f5d1633476a6b7e873f5"
requested_at: "2026-12-22T19:22:10Z"
verification: {"visual": "Entering room 24 from the north shows the front of the throne, inside the hall"}
topic_plan: "self"
fast_check: "test_room_props: a hand spot is in the room's own frame before its stretch"
deep_check: "Props bake, then room 24 seen from its north way"
landed: "938977aa15e1 2026-12-24"
landed_work: "fd3899faa2c9"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits"]
review: {"reviewer": "independent review for the acceptance page, 2026-12-24", "model": "claude-sonnet-5-6", "day": "2026-12-24", "sha": "95d38da78bdd", "verdict": "land", "check": ["exact_hand_smoke"], "remaining": "picture from the north way", "source": "<storage>/verify-queue/review-accept-1224.md", "landed": "938977aa15e1 2026-12-24", "topic": {}, "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
asked_user: "2026-12-24 938977aa15e1 d9f0dea7a9081d41 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1520 — silly spot for the throne, when you enter the room you face right the back of it

## Request and captured context

```json
{
  "context": {
    "current_room": "24",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "24"
  },
  "created_at": "2026-12-22T19:22:10Z",
  "description": "silly spot for the throne, when you enter the room you face right the back of it",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 101082,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 124.2,
      "looking_down_degrees": 36.3,
      "position": [
        107,
        5.57,
        66.23
      ]
    },
    "format": "webp",
    "height": 1080,
    "width": 1920
  },
  "request_id": "c3fa147b3b22f5d1633476a6b7e873f5",
  "rooms": [
    {
      "authored": {
        "centre": [
          34,
          -40.5
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1,
          2
        ],
        "storey": -3
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          34,
          -41,
          -3
        ]
      },
      "key": "mume:15923562",
      "map_id": "24",
      "mmapper_cell": [
        32,
        -37,
        0
      ],
      "name": "Felak Uzbad Khuzdul"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "10947ad3",
    "client_version": "0.3.0",
    "world_key": "",
    "received_at": "2026-12-22T19:22:18.606Z"
  }
}
```

## What the picture shows

**View:** The camera is high and tilted down (about 36°), looking south-east (heading 124°, between east and south). The viewed room is Felak Uzbad Khuzdul (map id 24), which is also the current room. Its listed exits are north and east. The player, Agronom, stands near the bottom centre of the view.

**What is drawn:**
- **Ground:** grey-tan stone floor tiles across the whole room, lit warmly in the middle and darker toward the edges.
- **Walls:** pale stone walls along the far (north and east) sides, rising to the top of the view. Lit torches or braziers sit on them at right and upper right.
- **Pillars:** about four tall pale stone pillars: one left of centre, one near the centre-bottom beside the player, and two on the right side.
- **Throne:** a dark, blocky black-rock throne sits just behind and beside the player at bottom centre, next to a pillar.
- **Rug:** a dark red-brown carpet lies right of centre.
- **Props:** many small dark silhouettes stand along the walls and across the floor (likely armour placeholders or generic props).
- **Other:** a faint smoke or mist band crosses the floor at the lower right. A cyan ring marks the player's tile. The minimap at top right shows the room with a white dot.

**What looks wrong against the request:**
- The request says that on entering you face the back of the throne. In the picture the throne is at the near side of the room, right beside the player, not against a far wall. It is hard to see from the view whether its back faces the entrance, so this is a guess.
- The throne is drawn as a plain black generic block, not a carved throne.
- Also seen: a pillar overlaps the throne and the player's area at bottom centre. Dark silhouettes stand where the context says armour should line the walls.

**Likely target:** the throne in room 24 (Felak Uzbad Khuzdul). I am fairly sure of the room. I am less sure which exact piece is meant, since the throne and the pillar beside it are both close to the player.

_Read at intake on 2026-12-22 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Entering The Hall of room 24 from the north or the east shows the front of the throne, not its back.
- The throne stands inside the hall, clear of the walls and of the ways.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1520.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-23 · 663aeeb65ae9 · independent Opus review of the corrections, fresh context

- reviewer: independent Opus review of the corrections, fresh context
- model: claude-opus-5-6
- day: 2026-12-23
- sha: 663aeeb65ae9
- verdict: land
- check: exact_hand_smoke
- remaining: bake, picture from the north way
- source: <storage>/mapedit-batch/1223/reports/review3-corrections.md
- recorded_by: 920c6d17-8ad0-4929-8bcc-6df922eaad44

## Independent review 2026-12-24 · 95d38da78bdd · independent review for the acceptance page, 2026-12-24

- reviewer: independent review for the acceptance page, 2026-12-24
- model: claude-sonnet-5-6
- day: 2026-12-24
- sha: 95d38da78bdd
- verdict: land
- check: exact_hand_smoke
- remaining: picture from the north way
- source: <storage>/verify-queue/review-accept-1224.md
- recorded_by: 98eadd96-ad25-5797-8023-ee0843e66119

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
