---
id: "MAPEDIT.1482"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "eb9fc9e63eb9e349e263b36605eb92c2"
requested_at: "2026-12-19T23:33:55Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Compare the bed footprint and wall planes before and after restoring the ground floor."
deep_check: "Revisit 117661 at the reported camera and from adjacent rooms after exit and return. The entire bed stays inside the correct house with clearance from its wall. Check through the cutaway and from the yard."
landed: "89cca6448a11 2026-12-22"
landed_work: "e545d9f8942c"
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "House Kit", "House kit", "a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
review: {"reviewer": "independent review for the acceptance page, 2026-12-24", "model": "claude-sonnet-5-6", "day": "2026-12-24", "sha": "95d38da78bdd", "verdict": "land", "check": ["test_wall_furniture_census.py", "prop_footprint_smoke"], "remaining": "no picture of the house", "source": "<storage>/verify-queue/review-accept-1224.md", "landed": "89cca6448a11 2026-12-22", "topic": {}, "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
asked_user: "2026-12-24 89cca6448a11 80cbf35e7147e30a the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1482 — Bed is looking out of the house wall. Props placement issue?

## Request and captured context

```json
{
  "context": {
    "current_room": "117661",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117661"
  },
  "created_at": "2026-12-19T23:33:55Z",
  "description": "Bed is looking out of the house wall. Props placement issue?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 154432,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 67.8,
      "looking_down_degrees": 21.6,
      "position": [
        3443.97,
        8.44,
        1217.9
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "eb9fc9e63eb9e349e263b36605eb92c2",
  "rooms": [
    {
      "authored": {
        "centre": [
          242,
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
          242,
          -111,
          0.56521737575531
        ]
      },
      "key": "mume:14712462",
      "map_id": "117661",
      "mmapper_cell": [
        242,
        -111,
        0
      ],
      "name": "Open Yard"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:34:02.214Z"
  }
}
```

## What the picture shows

**View:** The camera stands south-west of the yard and looks north-east (heading 67.8°, about east-north-east). It is raised (height 8.44) and tilted down 21.6°. The viewed room is Open Yard (map id 117661), and the player's figure stands on its green ground.

**What is drawn:**
- **Left (north-west):** A blue half-timbered building wall with brown beams and framed windows. A lantern stands on a post in front of it, with cobblestone ground beside it.
- **Centre-left:** The grey-beige cobblestone area sits behind the yard's north-west edge.
- **Centre:** The flat green-grey ground of Open Yard, with a hooded, cloaked figure standing on a cyan selection ring.
- **Centre-top:** A tan arched wooden door in a low wall. A basin or fountain sits behind it.
- **Right-back:** A darker wooden plank area with a bench at its front edge and another bench further back. Thatched buildings and a lantern post are at the top right.
- **Overlays:** Translucent yellow light beams cross the upper right. Small dark shrubs are scattered on the green ground.

**What looks wrong against the request:**
- The request says a bed sticks out of a house wall. I cannot see a bed in this picture. The nearest candidates are the wooden bench at the dark plank area's front edge and the flat dark rectangles on the planks, but I cannot confirm either is a bed.
- No house wall visibly intersects a bed in this view. The blue timber building is on the far left, not on the yard's edge.

**Also seen:**
- Translucent grey box-like slabs run along the south (near) edge of the green ground, looking like ghost or unfinished wall geometry.
- Shrub clusters are drawn as loose, floating triangle fragments.
- Light beam overlays and a flat dark plank panel appear over the ground.

**Likely target:** Open Yard, map id 117661. I am fairly confident about the room, since it is the only captured room and the viewed room. I am unsure which prop is the bed, since the bed is not clearly visible.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- The entire bed stays inside the correct house with clearance from its wall. Check through the cutaway and from the yard.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for the Bree prototype check. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

2026-12-20 local prototype. The Dainty Home (117660) west bed reached x = −8.25 m through the wall into the Open Yard. The furnishing slot had only 0.75 m inset. PropSlots now checks the declared footprint against the drawn inner face before accepting a new or saved position. In three loaded views the bed remains present and ends at −7.40 m, 0.10 m inside the −7.50 m face. The footprint smoke passed 16 checks. Undo by reverting the MAPEDIT.1482 furniture commit. Whole-room visual acceptance and batch remain pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1482.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Use bree_houses_probe.gd and inspect the bed from outside and through the cutaway. Keep individual visual acceptance pending.

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture shows the house the bed stuck out of: in the request it stands east of the yard (right), but 117661-player faces the north house, whose closed half-timbered wall has no bed in it, with the east side out of frame in shadow; 117661-overview shows only roofs.
Missing view: room 117661, eye height from the yard facing east at the house where the bed was, and through its cut-away inside
Capture plan: bd1a83f1125b2982aa2ed09e8e1e2903c6b731f075744720f08a0d07b8bb9009

## Independent review 2026-12-24 · 95d38da78bdd · independent review for the acceptance page, 2026-12-24

- reviewer: independent review for the acceptance page, 2026-12-24
- model: claude-sonnet-5-6
- day: 2026-12-24
- sha: 95d38da78bdd
- verdict: land
- check: test_wall_furniture_census.py, prop_footprint_smoke
- remaining: no picture of the house
- source: <storage>/verify-queue/review-accept-1224.md
- recorded_by: 98eadd96-ad25-5797-8023-ee0843e66119

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
