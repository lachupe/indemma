---
id: "MAPEDIT.1498"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3eb6fc153124396c2a37cb6886278332"
requested_at: "2026-12-19T23:47:04Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Inspect overlapping surfaces of the kit and underlying wall at 3914."
deep_check: "Revisit 3911 at the reported camera and from adjacent rooms after exit and return. The horizontal timber east then north stays steady during orbit and zoom."
landed: "89cca6448a11 2026-12-22"
landed_work: "e545d9f8942c"
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "House Kit", "House kit", "a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
review: {"reviewer": "independent review for the acceptance page, 2026-12-24", "model": "claude-sonnet-5-6", "day": "2026-12-24", "sha": "95d38da78bdd", "verdict": "land", "check": ["test_house_framing.py"], "source": "<storage>/verify-queue/review-accept-1224.md", "landed": "89cca6448a11 2026-12-22", "topic": {}, "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
asked_user: "2026-12-24 89cca6448a11 48df55c77ada6191 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1498 — this house E N is flickering. The timber horizontal line, like on the next house is overlapping with

## Request and captured context

```json
{
  "context": {
    "current_room": "3911",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3911"
  },
  "created_at": "2026-12-19T23:47:04Z",
  "description": "this house E N is flickering. The timber horizontal line, like on the next house is overlapping with something and flickers",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 245082,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 22.6,
      "looking_down_degrees": 25.4,
      "position": [
        3047.89,
        14.46,
        -389.27
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "3eb6fc153124396c2a37cb6886278332",
  "rooms": [
    {
      "authored": {
        "centre": [
          217,
          -9
        ],
        "frame": "space:fornost-erain",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          217,
          -9,
          0
        ]
      },
      "key": "mume:7804456",
      "map_id": "3911",
      "mmapper_cell": [
        217,
        -9,
        0
      ],
      "name": "Junction on the King's Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:47:10.506Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks north-northeast (heading 22.6°, north is up on the map), tilted down 25.4° with a 40° field of view. The camera sits far from room 3911's display position (camera x≈3048, z≈-389; room at x≈217, z≈0), so it is not standing in the room. The viewed room is 3911, "Junction on the King's Road", and the scene is a town plaza.

**2. What is drawn:**
- **Ground:** Large grey-tan cobblestone plaza filling the centre and foreground.
- **Centre-right:** A two-storey pale stone building with a flat roof, a small chimney, and an arched pale door-window at its base. Lantern posts stand beside it (near the door, and at the right corner).
- **Right:** A taller stone house with a yellow-brown tiled gable roof and a dark brown horizontal timber band under its upper windows. This is the "next house" the request mentions.
- **Back-left:** Whitish plaster walls with a small brown wooden door, and a brown tiled roof.
- **Left foreground:** A large brown tiled roof slope over grey stone wall.
- **Lower right:** A semi-transparent red-tinted block with a window frame, overlapping the plaza and the building edge.
- **Figure:** A small dark figure with a cyan ring (the selection/viewed marker) in the middle of the plaza.
- **Props:** Lanterns on posts, a small box at upper right, and a wooden post with a lamp.

**3. What looks wrong:**
- **Red translucent block, lower right:** This is the most likely cause of the flicker. It overlaps the ground and building edge and is not a plausible solid building; it should be removed or set to match the surroundings.
- **Timber band, right house (about x 1235–1515, y 200–240):** It runs into the corner of the stone block and may clip there. The request says it should not overlap the neighbour, so it needs its own clear placement.
- **Also seen:** A raised grey ledge at lower right (around x 1125–1200, y 690–760) and a thin grey slab along the plaza edge near the left wall. The flicker itself cannot be confirmed from a still image.

**4. Likely target:** Room 3911 (Junction on the King's Road), high confidence it is the viewed room. Medium-low confidence that the flicker comes from the red translucent overlay block in the lower right rather than the timber band. The request's "E N" house label is unclear, so I could not match it to a specific building.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- The horizontal timber east then north stays steady during orbit and zoom.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for house prototype review. Preserve the Fornost exterior and entrance. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1498.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Check timber stability across the active storey during movement and zoom. Keep individual visual acceptance pending.

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): stills cannot show this: flicker needs a slow pan. In 3911-player the house to the north-east is now a stone house with a flat roof and no horizontal timber band, and no stippling shows on any wall, but only a recording can show that nothing flickers.
Missing view: room 3911, eye height facing the house north-east and the next house, a recording with a slow pan and zoom
Capture plan: 1ee1e3df968944a3f879448bdc171da82565dbe0ddb58bbedc82837e3cad9126

## Independent review 2026-12-24 · 95d38da78bdd · independent review for the acceptance page, 2026-12-24

- reviewer: independent review for the acceptance page, 2026-12-24
- model: claude-sonnet-5-6
- day: 2026-12-24
- sha: 95d38da78bdd
- verdict: land
- check: test_house_framing.py
- source: <storage>/verify-queue/review-accept-1224.md
- recorded_by: 98eadd96-ad25-5797-8023-ee0843e66119

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
