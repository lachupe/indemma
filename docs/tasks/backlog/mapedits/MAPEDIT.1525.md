---
id: "MAPEDIT.1525"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1821a9ee501adf42ab037a5faf47dfb9"
requested_at: "2026-12-23T23:09:37Z"
follows: "MAPEDIT.1442"
verification: {"visual": "Offline, the Noon / Clear / Dry row and the place picture share top and bottom edge"}
topic_plan: "self"
fast_check: "offline_world_smoke"
deep_check: "quick_gate --landing"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedit workers session", "Mapedits", "lead session"]
landed: "b869df02b1c5 2026-12-24"
landed_work: "87f6f9163f47"
review: {"reviewer": "wave 3 reviewer (fresh read-only agent)", "model": "Sonnet 5.6", "day": "2026-12-24", "sha": "b869df02b1c5", "verdict": "land", "check": ["offline_world_smoke"], "remaining": "The user's look in the game. With no place picture the row can overlap what stands below the minimap, as before this change.", "source": "<storage>/mapedit-batch/1223/reports/review-wave3.md", "topic": {}, "recorded_by": "920c6d17-8ad0-4929-8bcc-6df922eaad44", "landed": "b869df02b1c5 2026-12-24"}
asked_user: "2026-12-24 b869df02b1c5 e730f95aae292456 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1525 — align the buttons

## Request and captured context

```json
{
  "context": {
    "current_room": "1",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1"
  },
  "created_at": "2026-12-23T23:09:37Z",
  "description": "align the buttons",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 106112,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 1.5,
      "looking_down_degrees": 39.8,
      "position": [
        31.02,
        17.66,
        60.88
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "1821a9ee501adf42ab037a5faf47dfb9",
  "rooms": [
    {
      "authored": {
        "centre": [
          28,
          -36.5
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
          28,
          -37,
          -3
        ]
      },
      "key": "mume:9982930",
      "map_id": "1",
      "mmapper_cell": [
        26,
        -35,
        0
      ],
      "name": "Kizdin Crafts"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-23T23:09:46.641Z"
  }
}
```

## What the picture shows

**View:** The camera stands south of the room and looks north (heading about 1.5°, so essentially north-up on the map), tilted down about 40° from roughly 17.7 units up. The viewed room is Kizdin Crafts (map id 1), which is also the current room. The player figure stands on the floor near the lower centre of the picture.

**What is drawn:**
- **Floor:** Large square grey-brown flagstones fill the centre and right, lit by torchlight. The left third is a darker, rougher cobble texture, which looks like a different ground type.
- **Back wall (north, far):** A tall stone wall with recessed arched alcoves. A dark arched doorway sits centre-left, with a lighter arched recess to its right. Two flames are mounted on the wall, one centre-right and one far right.
- **Platform (north, middle distance):** A raised, stepped stone block with dark seats or pillars on top, rising toward the top of the picture.
- **Props:** A small dark pedestal or brazier stands in front of the wall, centre-right. A dark tall shape (statue or pillar, a guess) stands near the bottom centre-left.
- **Left-centre:** A pale stone block, partly on the floor, with a small upward arrow marker beside it.
- **Labels:** No 3D labels. The minimap in the top right is a separate UI element.

**What looks wrong against the request ("align the buttons"):**
- The request names "buttons", but I cannot clearly identify any button objects in the picture. The likely candidates are the small dark wall fixtures and the alcove recesses on the north wall, which look unevenly placed. This is a guess.
- The room text says the north exit is a door, and the doorway is drawn. Its alignment with the wall is not clearly off.
- **Also seen:** The small upward arrow beside the pale block looks like an exit marker standing on the floor. The pale block seems to sit partly sunken into the floor. The texture change on the left floor is abrupt. The room text reports smoke drifting west and woven tracery on the ceiling, but neither is visible in the picture.

**Likely target:** Kizdin Crafts (map id 1). Confidence in the room is high, since it is the only captured room. Confidence in which wall features are the "buttons" is low.

_Read at intake on 2026-12-24 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The Noon / Clear / Dry row and the place picture under the minimap share one top edge and one bottom edge.
- With no picture shown, the row ends at the minimap's right edge, with the same gap below the minimap.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1525.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Triage 2026-12-24 (Mapedits)

Interface, not the map: the picture shows the Noon / Clear / Dry buttons and the place picture under the minimap not lining up with each other or with the minimap's edge. Which buttons is meant is being asked of the user. Owner: the client track (offline_world.gd / sky_preview.gd).

## Answer 2026-12-24

The user, 2026-12-24, asked which buttons should line up: "Noon/Clear/Dry row".

## Independent review 2026-12-24 · b869df02b1c5 · wave 3 reviewer (fresh read-only agent)

- reviewer: wave 3 reviewer (fresh read-only agent)
- model: Sonnet 5.6
- day: 2026-12-24
- sha: b869df02b1c5
- verdict: land
- check: offline_world_smoke
- remaining: The user's look in the game. With no place picture the row can overlap what stands below the minimap, as before this change.
- source: <storage>/mapedit-batch/1223/reports/review-wave3.md
- recorded_by: 920c6d17-8ad0-4929-8bcc-6df922eaad44

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
