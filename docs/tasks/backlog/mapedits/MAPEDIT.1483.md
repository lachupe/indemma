---
id: "MAPEDIT.1483"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b31c0dc6dab079d7c4c8c7941c2d27a4"
requested_at: "2026-12-19T23:34:06Z"
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Check the ground source, room text and material at the reported camera."
verification: {"visual": "The flat Open Yard at 117661 reads as tended ground with stone paths over white gravel, planting and water features. Show the transition to the street and both clear paths."}
deep_check: "Check the yard and west fence from both sides. Preserve the entrances of the real houses and north and south travel. Compare the original camera with a view from the path."
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "98eadd96-ad25-5797-8023-ee0843e66119", "House Kit", "House kit", "Tickets Verification", "a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
landed: "75eaca60e239 2026-12-25"
landed_work: "7b89bb9e8399"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1483 — Why is this terrain so plain?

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
  "created_at": "2026-12-19T23:34:06Z",
  "description": "Why is this terrain so plain?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 71866,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 181.5,
      "looking_down_degrees": 32.3,
      "position": [
        3456.31,
        10.76,
        1201.2
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "b31c0dc6dab079d7c4c8c7941c2d27a4",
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
    "received_at": "2026-12-19T23:34:13.025Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks south (heading 181.5°, so the far edge is north), tilted about 32° down, from a raised position above the yard. The player stands in the middle of room 117661 (Open Yard), which is also the viewed room and the current room.

**2. What is drawn:**
- **Ground:** A large, flat, pale olive-grey surface fills most of the view with almost no tonal variation.
- **Far (north):** A darker, brownish raised or shaded platform runs across the top edge, with a small stone step at its upper left. A faint grey rectangular slab sits on it near the centre top, with a faint outline at upper right.
- **Right (east):** A tall grey stone wall with block texture runs diagonally, casting a dark shadow across the ground.
- **Left (west):** Semi-transparent buildings or walls with a wooden bench standing at the edge of the yard.
- **Near (south):** A cobblestone-paved area occupies the bottom left, outside the olive ground.
- **Props and scatter:** Dark, angular shrub or debris clumps are scattered across the ground, densest at lower right. A small rock pile with a plant stands at right-middle.
- **Figure:** A player in a dark coat stands centre, with a cyan selection ring at their feet.

**3. What looks wrong against the request:** The request asks why the terrain is so plain. The olive ground in room 117661 is a single flat colour with no grass, dirt, or surface variation. Only the dark clumps and the rock pile break it up. The cobblestone patch at bottom left is textured, so the plain yard stops abruptly at its edge.

Also seen:
- The left-side buildings are semi-transparent.
- The dark clumps look flat or floating rather than rooted.
- The faint grey slab and outline on the far platform look like stray geometry.
- The cast shadows along the east wall are hard-edged.

**4. Likely target:** Room 117661 (Open Yard, map id 117661), the only captured room. I am highly confident, since it is the viewed and current room. The most likely subject is its ground surface.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- The yard has locally supported soil detail and a visible transition to the street, without obscuring exits or adding invented buildings.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for the Bree prototype check. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

2026-12-20 local prototype, pending review. The reported camera in <storage>/bree-slope1/1483.png shows the soil and sparse growth with a clear entrance. The shaded wall appears very dark. Review the street transition separately.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1483.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Inspect the courtyard transition over shared outdoor terrain. Keep individual visual acceptance pending.

## Verification 2026-12-24: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: 117661-player shows the Open Yard as a flat grass lawn with a few tufts and bare-earth patches beside the cobbles; no paths, gravel, planting or water anywhere in the yard, so it is still plain ground. 117661-overview shows the same plain green plot.

Look at: room 117661, the whole Open Yard floor and its edge to the street, eye height

Pictures:
- <storage>/verify-queue/deepseek-1224/b17/MAPEDIT.1483/117661-player.png
- <storage>/verify-queue/deepseek-1224/b17/MAPEDIT.1483/117661-overview.png

## Rework 2026-12-24: checked again, send back for re-fixing

Checked again by the verification session on the pictures of main 8cbc59f499 (the user, 2026-12-24: "Double check yourself the failures and send them back with explanation, for re-fixing"). Where this differs from the Verification section above, this holds. Partly better than the request picture (the yard now has grass texture and dirt patches), but it is still an empty lawn with no planting, path or objects (117661-player). No commit addressed this ticket.

## Note 2026-12-24

Re-fix 2026-12-24, branch mapedit/refix-a-1224 @ 2c4d3b4f28. Cause: the room's reading gave only a fence and flowers. Change: spec tools/place_by_hand/mapedit_20261224_bree_yard.json (gravel trodden north and south, 17 stone slates, 2 pools, 10 flower beds). NOT APPLIED: layout_hand.json is unchanged; run tools/place_by_hand.py apply on that spec (needs Godot; dry-run passes), then check and commit the layer and applied list. Unchecked: apply, check, gate, pictures. A test_warm_declared run (tiny, python) was made on the held machine by mistake.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
