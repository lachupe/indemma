---
id: "MAPEDIT.1473"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6aa0cd499a90909f5deed1eb516d443f"
requested_at: "2026-12-18T22:48:22Z"
verification: {"visual": "Room 97310 lowered to continuous lower section S W W W"}
topic_plan: "self"
fast_check: "place_by_hand.py check + test_specs_apply"
deep_check: "quick_gate --landing + bake + visual check"
landed: "53467f21163a 2026-12-19"
implementers: ["agy-ca702afd"]
review: {"reviewer": "independent review for the acceptance page, 2026-12-24", "model": "claude-sonnet-5-6", "day": "2026-12-24", "sha": "95d38da78bdd", "verdict": "land", "remaining": "pictures too dark; the user looks", "source": "<storage>/verify-queue/review-accept-1224.md", "landed": "53467f21163a 2026-12-19", "topic": {}, "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
asked_user: "2026-12-24 53467f21163a 79464c721f0b18c5 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1473 — this room shall go LOWER to the ground of the lower section S W W W should be all one continuous sec

## Request and captured context

```json
{
  "context": {
    "current_room": "97310",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "97310"
  },
  "created_at": "2026-12-18T22:48:22Z",
  "description": "this room shall go LOWER to the ground of the lower section S W W W should be all one continuous section",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 41250,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 3.4,
      "looking_down_degrees": 25,
      "position": [
        -21.44,
        39.85,
        205.88
      ]
    },
    "format": "webp",
    "height": 1080,
    "width": 1920
  },
  "request_id": "6aa0cd499a90909f5deed1eb516d443f",
  "rooms": [
    {
      "authored": {
        "centre": [
          25,
          -42
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          25,
          -42,
          -0.67391300201416
        ]
      },
      "key": "mume:667641",
      "map_id": "97310",
      "mmapper_cell": [
        24,
        -40,
        0
      ],
      "name": "Dum Khazdul"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "10947ad3",
    "client_version": "0.2.3",
    "world_key": "",
    "received_at": "2026-12-18T22:48:30.179Z"
  }
}
```

## What the picture shows

**1. View:** The camera is far south of the rooms, looking north (heading 3.4°, almost exactly north) and tilted down about 25°. It sits high above the floor. The viewed room is Dum Khazdul (map id 97310).

**2. What is drawn:**
- **Ground:** Cobbled and flagstone floors in warm torchlight. The south-east area (near the bottom of the picture) is lighter cobbles, and the south-west area is darker flagstones. The centre-left has a flat, darker, glowing patch that looks recessed.
- **Walls:** Grey stone walls form the outer boundary on the north, east and south. Lower stone wall segments cut across the middle, one running east-west behind the centre patch and one short wall stub on the right.
- **Openings and stairs:** A dark rectangular pit or opening sits on the far north side, marked by a small down arrow. Two grey triangular ramp or stair shapes stand on the floor, one on the left and one on the right, each marked by an up arrow. A third up arrow sits in the south-west flagstones.
- **Props:** Wall torches throughout, a floor grate at the left, and a small dark figure near the north-east corner.

**3. What looks wrong:** The centre patch (around the middle of the picture) appears to sit level with its neighbours, or only slightly lower, rather than clearly sunk. The request asks for this room to go lower to the ground of the lower section, and for the S, W, W, W rooms to form one continuous section. The wall stub and step-like grey ramps between the rooms appear to break that continuity.

Also seen: the grey ramp shapes look like floating or standing exit markers rather than integrated floor. The north pit with its down arrow looks like an exit opening that stands out from the floor. Walls at the north-east corner overlap at the top edge.

**4. Likely target:** Dum Khazdul (97310), the viewed room, is most likely the centre glowing patch. I am moderately confident (about 60%) because the room is the viewed room, but the captured rooms do not list the S, W, W, W neighbours, so I cannot confirm which floor pieces they are.

_Read at intake on 2026-12-19 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Room 97310 (Dum Khazdul) is lowered to match the ground elevation of the lower section (S, W, W, W) so they form one continuous section.

Capture rooms: 97310

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1473.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): the pictures are too dark to judge (mean brightness 19): the floors of room 97310 and of the lower S/W/W/W section are only dimly lit, so whether 97310 was lowered to one continuous floor level cannot be seen reliably
Missing view: room 97310, brighter eye-height view from inside looking south/west across the floor to the lower S/W/W/W section, showing the floor step is gone and one continuous section
Capture plan: 66a52a7d8a25e10219d5e3582f914bb9cc62366af8e021d264fdf51f1c28d96f

## Independent review 2026-12-24 · 95d38da78bdd · independent review for the acceptance page, 2026-12-24

- reviewer: independent review for the acceptance page, 2026-12-24
- model: claude-sonnet-5-6
- day: 2026-12-24
- sha: 95d38da78bdd
- verdict: land
- remaining: pictures too dark; the user looks
- source: <storage>/verify-queue/review-accept-1224.md
- recorded_by: 98eadd96-ad25-5797-8023-ee0843e66119

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
