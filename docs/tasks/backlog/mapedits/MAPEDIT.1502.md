---
id: "MAPEDIT.1502"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "24fadbdf5838e5f6559ff72ccd8611af"
requested_at: "2026-12-19T23:48:43Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Check street dressing against actual frontage and way spans."
deep_check: "Revisit 3923 at the reported camera and from adjacent rooms after exit and return. The pavement fits the street without an isolated fragment."
landed: "cc159cf77cc9 2026-12-22"
user_word: {"quote": "close", "day": "2026-12-24", "source": "the verification session: the user's answer to whether to close the 15 passes the tool refused", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1502 — This piece of pedestrian walk way is placed wrongly. and only partially

## Request and captured context

```json
{
  "context": {
    "current_room": "3923",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3923"
  },
  "created_at": "2026-12-19T23:48:43Z",
  "description": "This piece of pedestrian walk way is placed wrongly. and only partially",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 275732,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 263,
      "looking_down_degrees": 23.7,
      "position": [
        3112.23,
        10.09,
        -418.62
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "24fadbdf5838e5f6559ff72ccd8611af",
  "rooms": [
    {
      "authored": {
        "centre": [
          219,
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
          219,
          -9,
          0
        ]
      },
      "key": "mume:10609179",
      "map_id": "3923",
      "mmapper_cell": [
        219,
        -9,
        0
      ],
      "name": "Short Street"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:48:48.937Z"
  }
}
```

## What the picture shows

1. **View:** The camera looks west-southwest (heading 263°, close to west) and tilts about 24° downward, from high above the street. The player's figure stands in the open cobbled street near the centre of the frame, marked by a cyan ring on the ground. The captured room is Short Street (map id 3923), which is the viewed and current room. Its display position (219, -9, 0) is far from the camera position (3112, 10, -418), so I cannot confirm from the picture alone that the player stands in 3923.

2. **What is drawn:**
   - **Ground:** light grey-beige cobblestones across the whole street.
   - **Left (south side in this view):** a white-stone house with a thatched brown roof and a dark-framed window. A pale grey kerb runs diagonally from the far left-centre toward the lower left.
   - **Right (north side in this view):** a tall white-stone building with thatched roof, dark horizontal trim and windows. Its base meets the street directly.
   - **Right, middle distance:** a pale grey flat strip, a raised walkway slab, running from about mid-street toward the foreground and ending abruptly near the lower right.
   - **Props:** a black iron lamp post in the foreground, others in the middle and far distance; a drying rack with a dark cloth at the left; a dark metal bin against the right wall.
   - **Far end:** a building with a thatched roof and stone walls closes the street.

3. **What looks wrong against the request:** The request says the walkway is placed wrongly and only partly. The grey walkway slab on the right runs parallel to the building wall but starts in mid-street, not at the house corner, and stops short of the far end. A gap of cobblestones shows between the slab and the wall base at its lower end. The slab appears to be set in from the wall rather than along it.
   - **Also seen:** the left kerb looks like a separate raised edge that may not match the right walkway's position or height.

4. **Likely target:** Short Street (3923), the walkway piece on the right side. Confidence is moderate, because the walkway is the only pale slab feature in the view and the room is the only captured one, but I cannot confirm the room boundaries from the picture.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- The pavement fits the street without an isolated fragment.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for house prototype review. Preserve the Fornost exterior and entrance. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1502.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Prototype 9051b3aeef joins walks and lowers their ends at openings. Inspect Short Street after all frontage changes. Keep individual visual acceptance pending.

## Note 2026-12-21

Pictures on main f8f05de054, 2026-12-21, original camera, read by the lead and by an independent reviewer. PART: walks run along the fronts, but slabs cross the street's east end. A chimney hides the rest of this view.

## Closed by the user, 2026-12-24

> close

Source: the verification session: the user's answer to whether to close the 15 passes the tool refused. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
