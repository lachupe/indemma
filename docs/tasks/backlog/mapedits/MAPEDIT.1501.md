---
id: "MAPEDIT.1501"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8896011963bd0e95c286001bc575713b"
requested_at: "2026-12-19T23:48:16Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Check the prototype facade against the actual baked opening."
deep_check: "Revisit 3911 at the reported camera and from adjacent rooms after exit and return. The west entrance to 3929 is visible and usable from both sides."
landed: "cc159cf77cc9 2026-12-22"
user_word: {"quote": "close", "day": "2026-12-24", "source": "the verification session: the user's answer to whether to close the 15 passes the tool refused", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1501 — entrance west is missing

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
  "created_at": "2026-12-19T23:48:16Z",
  "description": "entrance west is missing",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 236722,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 292.7,
      "looking_down_degrees": 32.9,
      "position": [
        3083.83,
        18.13,
        -405.63
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "8896011963bd0e95c286001bc575713b",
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
    "received_at": "2026-12-19T23:48:22.558Z"
  }
}
```

## What the picture shows

**View:** The camera stands high and behind the plaza, looking down about 33° toward heading 292.7°, which is west-northwest (mostly west, slightly north). The viewed room is 3911, "Junction on the King's Road" (map id 3911, key mume:7804456). The camera position (x 3083, z -406) is far from the room's display position (217, -9, 0), so the frame may differ; this is unverified.

**What is drawn:**
- **Ground:** Light grey-tan cobblestone plaza filling the whole middle and foreground. A paler, sandy patch shows at the top right, beyond the walls.
- **Figure:** A hooded figure stands near centre, with a cyan ring under its feet, likely marking the player or a selection.
- **Props:** Three dark iron lamp posts or pumps: one far left, one centre-left in the foreground, and one bottom right by the near building.
- **Far/north side (top of view):** A brown thatched-roof building with a pale stone base. Beside it, a low white stone wall with a wooden door set into a recess. A stone wall with an arched opening (doorway) sits right of centre.
- **Left/south side:** A long, low stone wall runs along the left edge, with a dark slate roof on a building behind it at top left. There is no visible gap in this wall.
- **Near/right side (east):** A pale stone building with a window, its wall and a pillar at the plaza edge.
- **Bottom left:** A beige-pink building and roof slab in the foreground.

**What looks wrong against the request ("entrance west is missing"):**
- The west side of the room should show an exit, but the far-left wall (the side the camera faces) shows no opening or doorway. Given the heading, this is the most likely gap, but the exact wall is uncertain.
- The doorway in the centre-right wall is an existing opening. It is probably not the west exit, since it lies to the north-west side of the view, not on the west edge.

**Also seen:**
- Thin grey slabs sit at the foot of the right pillar and along the top-left wall edge; these may be overlapping wall pieces.
- The wooden door in the upper wall is set into a recess, possibly an exit drawn inside a wall.

**Likely target:** Room 3911 (Junction on the King's Road), the viewed and current room. I am fairly sure about the room. The missing west exit being the far-left wall is a guess (moderate confidence).

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- The west entrance to 3929 is visible and usable from both sides.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for house prototype review. Preserve the Fornost exterior and entrance. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1501.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Check way ownership and the return from 3929 including the leaf sweep. Keep individual visual acceptance pending.

## Note 2026-12-21

Pictures on main f8f05de054, 2026-12-21, original camera, read by the lead and by an independent reviewer. PART: the west entrance is there, but a slit is open between the lower and the upper storey.

## Closed by the user, 2026-12-24

> close

Source: the verification session: the user's answer to whether to close the 15 passes the tool refused. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
