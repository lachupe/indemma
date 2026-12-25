---
id: "MAPEDIT.1488"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "dfea72d37e9340b872c05cb92c18e3bd"
requested_at: "2026-12-19T23:37:13Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Compare 119367 east and 119462 west with actual baked wall holders and the roof selection."
deep_check: "Revisit 117710 at the reported camera and from adjacent rooms after exit and return. Both sides of the lane show the appropriate houses enclosing their doors. No isolated leaf or uncovered interior remains when seen from the road."
landed: "cc159cf77cc9 2026-12-22"
review: {"reviewer": "independent review for the acceptance page, 2026-12-24", "model": "claude-sonnet-5-6", "day": "2026-12-24", "sha": "95d38da78bdd", "verdict": "land", "check": ["test_bree_crowns.py", "structure_dial_smoke"], "source": "<storage>/verify-queue/review-accept-1224.md", "landed": "cc159cf77cc9 2026-12-22", "topic": {}, "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
implementers: ["House kit"]
asked_user: "2026-12-24 cc159cf77cc9 417f0f8aeb54a5dc the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1488 — Just a door, no house - something is still very wrong with the house handling

## Request and captured context

```json
{
  "context": {
    "current_room": "117710",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117710"
  },
  "created_at": "2026-12-19T23:37:13Z",
  "description": "Just a door, no house - something is still very wrong with the house handling",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 164666,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 55.8,
      "looking_down_degrees": 40.9,
      "position": [
        3452.84,
        44.52,
        1097.93
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "dfea72d37e9340b872c05cb92c18e3bd",
  "rooms": [
    {
      "authored": {
        "centre": [
          244,
          -102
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
          244,
          -102,
          0.826086938381195
        ]
      },
      "key": "mume:1960390",
      "map_id": "117710",
      "mmapper_cell": [
        244,
        -101,
        0
      ],
      "name": "Hummock Lane"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:37:19.399Z"
  }
}
```

## What the picture shows

**View**

The camera sits high and well above the scene, heading about 56° (between north and east, so north-east is up and to the right of the map), looking down about 41° at a 40° field of view. The viewed room is Hummock Lane (117710), which the player likely stands in or looks at. The camera position is far from the room's listed position, so the room is probably not centred in view.

**What is drawn**

- **Centre-bottom:** a large, semi-transparent tan-and-brown roofed block fills the foreground and hides much of the lower middle.
- **Road:** a tan dirt road runs diagonally from lower-left to upper-right, with two dark wheel-track strips. A small figure stands on it near the centre.
- **Left:** a yellow-thatched building with blue-grey walls and small windows. Upper-left is a green-walled house with a brown gable roof and an arched wooden door at ground level, plus a grey statue.
- **Centre-right:** a grey cobbled courtyard with a low stone wall, an arched wooden door in the wall, a fire or brazier, and a hedge behind it.
- **Right:** a large yellow-thatched building with an arched door on its upper wall and a ladder on the side. Below it is a flat pale-grey paved area with a stone parapet and another arched door.
- **Top centre:** a line of brown flat slabs climbs diagonally across the green ground, like a stair or ramp.

**What looks wrong against the request**

The request says "just a door, no house." The translucent tan-and-brown block in the foreground centre looks like a house mesh still drawn where only a door should be. The house walls and roofs on the left and right also look like full buildings rather than a single door.

Also seen: the brown slabs at top centre appear to float above the green ground. The pale grey flat area on the right looks like a slab with no clear base. Two small arrow glyphs (near lower-left centre and near the right building) appear to mark exits.

**Likely target**

Hummock Lane (117710) is the only captured room, so the request almost certainly points at it. I am fairly sure of that (about 80%). Which door is meant is a guess: the arched door at the base of the grey courtyard wall (about 40%) is the most likely candidate.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- Both sides of the lane show the appropriate houses enclosing their doors. No isolated leaf or uncovered interior remains when seen from the road.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for the Bree prototype check. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

2026-12-20 local prototype evidence. The hillside home now uses its actual way under one covering. The offline test passed open, cross, close, blocked return, reopen and return through 117710 east.

2026-12-20 local prototype, pending review. Verified both 117710 west and east through close, blocked travel, open, cross and return. Both houses cover their working doors before and after the visit in <storage>/bree-slope1/1488.png and return.png. Foreground roof fading still obscures part of the view.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1488.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Check the plots on both sides of Hummock Lane against their actual openings. Keep individual visual acceptance pending.

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): the stone wall with the lone door from the request is gone and the lane in 117710-player and 117710-overview is lined by whole houses (half-timbered west, green-roofed house with its door north, dark timber east). But two thatched roofs fade across the foreground of 117710-player and hide the house the player stands beside, so not every door on the lane can be checked for its house.
Missing view: room 117710, street eye height on Hummock Lane facing west and then east, each door with the house around it, no roof fade in front
Capture plan: 7b7bb64e3793431793fa3aad47e7526e437a8b9c319d496e3c8346c83011f2d4

## Independent review 2026-12-24 · 95d38da78bdd · independent review for the acceptance page, 2026-12-24

- reviewer: independent review for the acceptance page, 2026-12-24
- model: claude-sonnet-5-6
- day: 2026-12-24
- sha: 95d38da78bdd
- verdict: land
- check: test_bree_crowns.py, structure_dial_smoke
- source: <storage>/verify-queue/review-accept-1224.md
- recorded_by: 98eadd96-ad25-5797-8023-ee0843e66119

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
