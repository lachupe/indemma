---
id: "MAPEDIT.1467"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "fb2472656c187791a8a413ca2d0fde00"
requested_at: "2026-12-17T21:46:42Z"
verification: {"visual": "Verify requested layout/visual fix in reported room after bake"}
topic_plan: "self"
fast_check: "place_by_hand.py check and unit tests"
deep_check: "visual capture of reported room after bake"
landed: "94919b793685 2026-12-20"
implementers: ["agy-ca702afd"]
review: {"reviewer": "independent review for the acceptance page, 2026-12-24", "model": "claude-sonnet-5-6", "day": "2026-12-24", "sha": "95d38da78bdd", "verdict": "land", "remaining": "whether it reads as a fortress is the user's call", "source": "<storage>/verify-queue/review-accept-1224.md", "landed": "94919b793685 2026-12-20", "topic": {}, "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
asked_user: "2026-12-24 94919b793685 76c4e92d5bcdbf84 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
track: "House kit track"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1467 — East has to be a full room tower, with a normal entrance. This is our MORIA WEST GATE entrance. How 

## Request and captured context

```json
{
  "context": {
    "current_room": "9096",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9096"
  },
  "created_at": "2026-12-17T21:46:42Z",
  "description": "East has to be a full room tower, with a normal entrance. This is our MORIA WEST GATE entrance. How comes? Study",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 198152,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 11,
      "looking_down_degrees": 15.9,
      "position": [
        7241.59,
        21.49,
        398.06
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "fb2472656c187791a8a413ca2d0fde00",
  "rooms": [
    {
      "authored": {
        "centre": [
          479,
          -58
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
          479,
          -58,
          2.42102575302124
        ]
      },
      "key": "mume:13454619",
      "map_id": "9096",
      "mmapper_cell": [
        479,
        -58,
        0
      ],
      "name": "Smelly Plains"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-17T21:46:48.356Z"
  }
}
```

## What the picture shows

**View:** The camera stands well south of the scene, looking almost due north (heading 11°, slightly east of north), tilted down about 16° at a height of about 21 units with a 40° field of view. The viewed and current room is Smelly Plains (9096). The player figure stands in the open ground near the centre of the picture.

**What is drawn:**
- **Ground:** Pale sand-coloured open plain with scattered green grass tufts, dark boulders on the left, and larger pale rocks on the right.
- **Round tower (right, near the east side of the view):** A squat round stone hut with a dark, shingled conical roof. Its near-left face is a pale grey rough slab, and the right face is darker stone courses. No clear doorway is visible on the face shown.
- **Ruined walls (far right):** Broken stone wall fragments behind and to the right of the tower, not joined to it.
- **Ruin (far left):** A collapsed stone building with a dark doorway opening and broken roof edges.
- **Centre-far:** Low stone wall segments, a few trees and bushes, and a grey dome-shaped boulder.
- **Background:** A flat green plain, a dark water or lake strip behind the tower, and snow-capped mountains along the horizon under a pale sky.
- **Labels:** None drawn.

**What looks wrong against the request:** The request says the East side should be a full room tower with a normal entrance. The round tower on the right looks short and has no visible normal doorway; its visible face is a grey slab-like block, which looks like a wall piece standing in for a door. Also seen: the ruined walls beside the tower look detached from it, and the grey dome boulder and pale slabs near the tower may be stray or placeholder pieces.

**Likely target:** Only one room was captured, Smelly Plains (9096). The request most likely points at the round tower on its east side, which the request calls the Moria West Gate entrance. I am moderately confident about the tower. I cannot identify the east neighbour room, because no other room was captured.

_Read at intake on 2026-12-17 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- East of room 9096 (Moria West Gate) is a full room tower with a normal entrance.
- Capture rooms: 9096

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1467.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Carried over from MAPEDIT.1012 (2026-12-21)

The user: "east is a FORTRESS, not a village" and "noep, still not a fortress, check rendering rules for icons". The rule for icons belongs to FEAT.274.

## Map-edit package 2026-12-21

A cause outside the map data is filed as FIX.1364 (A model a hand gives a whole cell or more is drawn small, and no building can span two rooms).

## Independent review 2026-12-24 · 95d38da78bdd · independent review for the acceptance page, 2026-12-24

- reviewer: independent review for the acceptance page, 2026-12-24
- model: claude-sonnet-5-6
- day: 2026-12-24
- sha: 95d38da78bdd
- verdict: land
- remaining: whether it reads as a fortress is the user's call
- source: <storage>/verify-queue/review-accept-1224.md
- recorded_by: 98eadd96-ad25-5797-8023-ee0843e66119

## Note 2026-12-24

The user, 2026-12-24: all Moria tickets belong to the House kit session.

## Parked 2026-12-24

Parked (status unchanged: waiting on the user). The plan holds this is not a Moria ticket: the tower at 9096 is the entrance of a flooded escape tunnel, not of Moria; the words probably mean the look of the entrance. Give it back to Mapedits; fortress matters are FIX.1364's. Head ticket: FEAT.451 (hand-over for a fresh agent; plan and readings in the knowledge repo, readings/moria-hall-or-cavern-2026-12-24/plan/).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
