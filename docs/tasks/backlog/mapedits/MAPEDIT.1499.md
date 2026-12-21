---
id: "MAPEDIT.1499"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ab7b4ee35d2ce87184fb438fee415364"
requested_at: "2026-12-19T23:47:39Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Compare hinge and opening coordinates within the hallway frame."
deep_check: "Revisit 102536 at the reported camera and from adjacent rooms after exit and return. The north door fits its opening and clears the way."
implementers: ["a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
landed: "3695962465 2026-12-21"
stage: "shots"
stage_note: "Verifier \u00b7 visual \u00b7 Check every requested change in the reported room and inspect the whole room \u00b7 capture --queue"
---

# MAPEDIT.1499 — The door north is sitting at the wrong place

## Request and captured context

```json
{
  "context": {
    "current_room": "102536",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "102536"
  },
  "created_at": "2026-12-19T23:47:39Z",
  "description": "The door north is sitting at the wrong place",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 246178,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 8.7,
      "looking_down_degrees": 58.5,
      "position": [
        3005.47,
        28.04,
        -258.46
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "ab7b4ee35d2ce87184fb438fee415364",
  "rooms": [
    {
      "authored": {
        "centre": [
          214,
          -18
        ],
        "frame": "space:a-long-hallway",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:a-long-hallway",
        "position": [
          214,
          -18,
          0
        ]
      },
      "key": "mume:13148958",
      "map_id": "102536",
      "mmapper_cell": [
        214,
        -18,
        0
      ],
      "name": "A Comfortable Living Room"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:47:45.596Z"
  }
}
```

## What the picture shows

**View**

The camera sits high (y≈28) over the east side of the map, looking almost straight north (heading 8.7°, slightly east of north) and tilted down about 58.5°. The viewed and current room is 102536, "A Comfortable Living Room," the only captured room. The cyan ring on the floor near the centre-left marks the player's position.

**What is drawn**

- **Floor:** Large tan-grey cobblestone floor filling the centre and lower half, with a warm lamp-lit glow in the middle. A paler sandy floor patch sits in the north-centre area.
- **North side (far, top of view):** A stone wall running roughly east-west, with an arch opening near the centre-left and a second arch further right. A dark grate or pit sits in the room beyond it.
- **North-east (far right):** A lit brazier or chest with an orange glow stands against the north wall. Two dark chests or crates sit beyond the east wall.
- **East side (right):** A stone wall running diagonally toward the bottom right, with an orange wooden door near the lower right. A sack or barrel lies near the south-east corner.
- **West side (left):** A stone wall with an orange door-like frame at the lower left, and a dark arched opening further left.
- **Outside, top right:** Murky green-grey ground with scattered plants, presumably outside the room.

**What looks wrong**

- **North door:** The orange free-standing wooden door near the centre-left (about x 780, y 370–500) stands on the floor a short distance in front of the north wall. It should sit in the north wall line, roughly where the wall meets the arch at the centre. This is the most likely cause of the request.

**Also seen**

- The north wall has a gap and an arch right beside the displaced door, which may be part of the misalignment.
- The south and south-west edges run off the picture, so their state is unknown.

**Likely target**

Room 102536 "A Comfortable Living Room," its north exit door. Confidence: high for the room; high that the displaced door is the north door, since it is the only door standing off a wall.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- The north door fits its opening and clears the way.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for house prototype review. Preserve the Fornost exterior and entrance. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1499.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Prototype door measurements in kit-north1499 cover five trips and 361 checks. Inspect the actual opening at 102536. Keep individual visual acceptance pending.
