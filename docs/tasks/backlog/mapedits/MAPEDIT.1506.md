---
id: "MAPEDIT.1506"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b97351197ae16739ffffc4e6695fc9f9"
requested_at: "2026-12-19T23:51:05Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Compare road, gate, receiver and terrain elevations."
deep_check: "Revisit 11602 at the reported camera and from adjacent rooms after exit and return. Shadows meet the visible ground at the approach without a detached lower ground plane."
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "House Kit", "House kit", "a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
landed: "89cca6448a11 2026-12-22"
landed_work: "e545d9f8942c"
user_word: {"quote": "close", "day": "2026-12-24", "source": "the verification session: the user's answer to whether to close the 15 passes the tool refused", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1506 — Shadow falls on the ground which is like a storey below the city

## Request and captured context

```json
{
  "context": {
    "current_room": "11602",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11602"
  },
  "created_at": "2026-12-19T23:51:05Z",
  "description": "Shadow falls on the ground which is like a storey below the city",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 107966,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 5.9,
      "looking_down_degrees": 15.2,
      "position": [
        2971.17,
        13.47,
        2657.91
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "b97351197ae16739ffffc4e6695fc9f9",
  "rooms": [
    {
      "authored": {
        "centre": [
          212,
          -198
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          212,
          -198,
          0
        ]
      },
      "key": "mume:3763182",
      "map_id": "11602",
      "mmapper_cell": [
        248,
        -173,
        0
      ],
      "name": "Outside the South Gate of Tharbad"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:51:11.251Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands outside the city, a little south of the gate, and looks almost due north (heading 5.9°, slightly east of north). It is about 13 units high and tilts down about 15°. The player stands on the paved forecourt in front of the South Gate, so the viewed room is most likely "Outside the South Gate of Tharbad" (map id 11602), which is also the current room.

**2. What is drawn:**
- **Ground:** A large, flat, olive-green plane fills the whole lower half of the picture. It has no visible steps or slopes.
- **Forecourt:** Grey paved stone directly in front of the player, bordered by low kerbs and two paler strips running toward the gate.
- **Gate:** In the centre, a dark arched doorway in a grey stone gatehouse. Its top has merlons and ivy.
- **Walls:** Thick, weathered grey-stone walls run east and west from the gate to the picture edges. Their tops are crenellated. A square tower is at the far left.
- **Beyond the walls:** The city is higher. White-walled buildings with brown or ochre pitched roofs, a timber-framed cottage with a brown roof near left-centre, a blue water basin behind a low wall on the right, and terraced stone steps.
- **Shadows:** A long dark band of wall shadow lies on the green ground to the left, and another hard-edged shadow band lies on the ground to the right. A small dark blob sits in front of the gate.

**3. What looks wrong against the request:** The request says the shadow falls on ground about a storey below the city. The shadows do fall on the outer green ground, but that plane looks like a single flat level with no clear step. The height difference is only implied by the wall. This is a guess, and the drop may simply be the wall height.

Also seen:
- The shadow bands end in hard, straight edges.
- Faint thin dark lines run across the green ground from the forecourt corners, possibly marker or edge lines.
- The outer ground has no texture, so it may be a placeholder.

**4. Likely target:** Room 11602 "Outside the South Gate of Tharbad", with the outer ground and wall shadows as the pieces in question. I am fairly confident about the room, since it is the viewed and current room. I am less sure whether the ground-level difference or the shadow edges are the actual complaint.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- Shadows meet the visible ground at the approach without a detached lower ground plane.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for house prototype review. Preserve the Fornost exterior and entrance. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1506.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. The preview corrected the approach mesh at 11602 from minus 4.47 m to minus 0.02 m. Check the shadow meets the approach. Keep individual visual acceptance pending.

## Closed by the user, 2026-12-24

> close

Source: the verification session: the user's answer to whether to close the 15 passes the tool refused. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
