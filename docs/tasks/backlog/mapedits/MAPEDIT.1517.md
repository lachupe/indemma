---
id: "MAPEDIT.1517"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "790810cae863e795f91d155d9c192635"
requested_at: "2026-12-20T18:22:38Z"
verification: {"visual": "Between 117091 east and 117661 west show one tall timber fence from both rooms. No stone kit stack, gap or new exit."}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Inspect both baked faces and compare timber fence with the yard words"
deep_check: "Return from the reverse approach and compare with the supplied camera"
landed: "cc159cf77cc9 2026-12-22"
review: {"reviewer": "independent review for the acceptance page, 2026-12-24", "model": "claude-sonnet-5-6", "day": "2026-12-24", "sha": "95d38da78bdd", "verdict": "land", "check": ["structure_dial_smoke"], "remaining": "no new picture of the fence", "source": "<storage>/verify-queue/review-accept-1224.md", "landed": "cc159cf77cc9 2026-12-22", "topic": {}, "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
implementers: ["House kit"]
asked_user: "2026-12-24 cc159cf77cc9 e804cdf5afc31a6a the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1517 — this wall in bree looks a bit strange. which kit is it?

## Request and captured context

```json
{
  "context": {
    "current_room": "117091",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117091"
  },
  "created_at": "2026-12-20T18:22:38Z",
  "description": "this wall in bree looks a bit strange. which kit is it?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 228924,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 88.7,
      "looking_down_degrees": -7.8,
      "position": [
        -51,
        3.22,
        16
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "790810cae863e795f91d155d9c192635",
  "rooms": [
    {
      "authored": {
        "centre": [
          241,
          -111
        ],
        "frame": "space:bree",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          241,
          -111,
          0.347826093435287
        ]
      },
      "key": "mume:6790524",
      "map_id": "117091",
      "mmapper_cell": [
        241,
        -111,
        0
      ],
      "name": "Old East Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-20T18:22:45.256Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands west of the viewed room and looks east (heading 88.7°, nearly due east). It is about 3 units above the ground and tilts down about 8°, so it sees a street-level view of a wall. The viewed room is Old East Road (117091). The camera's position is about 290 units west of that room's position, so the picture may not be centred on it.

**2. What is drawn:**
- **Ground:** Large cobblestone paving in beige-grey, with a raised dark kerb and a light stone pavement strip along the wall's base.
- **Wall (centre, straight ahead):** A long stone wall of pale grey-brown blocks, split into bays by vertical pilasters. Each bay has a recessed, shadowed panel. A horizontal stone course runs across the middle, and the top edge has a row of small crenellated blocks.
- **Pillars:** Thicker square end pillars at each end, the right one overlapping a dark timber house.
- **Left:** A pale blue half-timbered house with a thatched roof and several windows.
- **Right:** A dark-timbered house with a large thatched roof and a lit window. Its lower wall is stone.
- **Far background:** A small gable and a thatched roof with a chimney, behind the wall.
- **Props:** Two small stone bollards with a chain or rope at the left base, a small pipe-like post near the centre-right base, and a wooden frame/sign at the lower right.
- **Sky:** Clear blue. No figures or labels are visible.

**3. What looks wrong:** The request asks which kit the wall is, not what is wrong with it. Things that look odd:
- The recessed bays are very dark, which makes the wall look like separate slabs rather than one solid run.
- The top crenellation looks like loose small blocks, and the course line is slightly out of line with the pillars.
- The wall ends abruptly in the right pillar, which runs into the neighbouring house.
- **Also seen:** the kerb has small gaps and misaligned pieces near the base, and the bollards and pipe stand as separate props.

**4. Likely target:** The wall is most likely a piece of Old East Road (117091), since it is the viewed room. Confidence is low to moderate, because the camera is not clearly inside that room and no other captured rooms are listed.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Between 117091 east and 117661 west show one tall timber fence from both rooms. No stone kit stack, gap or new exit.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1517.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Prototype 722414a14c fits the timber fence across grades. Inspect the street surface for duplicate posts. Keep individual visual acceptance pending.

## Note 2026-12-21

Pictures on main f8f05de054, 2026-12-21, original camera, read by the lead and by an independent reviewer. PART: a timber fence, with light slits in the middle bay and a dark shard at the lower right.

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture shows the wall: 117091-player stands in an open field far outside Bree and shows only the town's skyline, and 117091-overview is a high top-down view of the roofs. The request was taken at eye height in the street facing the stone wall.
Missing view: room 117091 at eye height in the street facing east toward 117661, the wall/fence the user photographed, and the same wall from 117661 facing west
Capture plan: 40026049fad43853e14ddd1ce5828c916cca3db938beaac8799be883114044aa

## Independent review 2026-12-24 · 95d38da78bdd · independent review for the acceptance page, 2026-12-24

- reviewer: independent review for the acceptance page, 2026-12-24
- model: claude-sonnet-5-6
- day: 2026-12-24
- sha: 95d38da78bdd
- verdict: land
- check: structure_dial_smoke
- remaining: no new picture of the fence
- source: <storage>/verify-queue/review-accept-1224.md
- recorded_by: 98eadd96-ad25-5797-8023-ee0843e66119

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
