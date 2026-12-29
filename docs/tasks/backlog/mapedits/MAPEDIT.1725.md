---
id: "MAPEDIT.1725"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e11d28fcf0e9e0de1ef4ebe0f1905383"
requested_at: "2026-12-29T01:07:21Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "The reported view shows the acceptance line met"}
topic_plan: "self"
fast_check: "the module of the changed bake step or data file"
deep_check: "picture of the reported view on the new bake"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening"]
user_word: {"quote": "Close all this tickets", "day": "2026-12-29", "source": "Hardening session, answering the list of six", "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
closed: "2026-12-29"
---

# MAPEDIT.1725 — erm, it looked much much better on the screenshots. Is it before the bake?

## Request and captured context

```json
{
  "context": {
    "current_room": "3373",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3373"
  },
  "created_at": "2026-12-29T01:07:21Z",
  "description": "erm, it looked much much better on the screenshots. Is it before the bake?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 237486,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 353.9,
      "looking_down_degrees": 25.5,
      "position": [
        3073.7,
        19.63,
        -80.16
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "e11d28fcf0e9e0de1ef4ebe0f1905383",
  "rooms": [
    {
      "authored": {
        "centre": [
          218,
          -29
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          218,
          -29,
          2.4634850025177
        ]
      },
      "key": "mume:1685212",
      "map_id": "3373",
      "mmapper_cell": [
        218,
        -29,
        0
      ],
      "name": "Before the Gates of Fornost"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T01:07:28.936Z"
  }
}
```

## What the picture shows

**1. View:** The camera is at ground level behind and south of the player, looking north (heading 353.9°, nearly due north) and tilted down about 25°. The player stands on the paved road in the lower centre, so the viewed room is 3373, "Before the Gates of Fornost", which is also the current room.

**2. What is drawn:**
- **Ground:** Sandy, grey-tan dirt covers most of the view. A paved road of brown-tan stone slabs runs from the foreground north toward the gate. Blue-grey puddle or water patches sit on the near paving. Grass tufts and scattered dark rocks lie to the left and right.
- **Gate (north, far):** A beige walled town with crenellated battlements and square towers. The arched gateway is in the middle of the north-facing wall, with a dark opening containing a stack of barrels or crates.
- **Town (north, beyond wall):** Pointed-roof buildings in tan and brown, with some green-topped trees and a few small props.
- **Left (west):** A tall grey-brown rock cliff.
- **Right (east):** A wooden signpost with arrow boards stands beside the road. Rocks and grass lie beyond it.
- **Background:** Pine trees and rocky slopes fill the top of the frame.
- **Figure:** A hooded brown-robed character stands on the road with a cyan ring under its feet, probably the player's selection marker.

**3. What looks wrong against the request:**
- The walls, gate and buildings are flat beige or tan with little texture, shading or colour variation. This fits the request's "looked much better on the screenshots" and suggests unbaked or placeholder lighting/textures. This is a guess, not confirmed.
- The paving has hard, flat-looking slabs and blue puddle patches that may be unbaked surface colour.
- Also seen: the road appears as a raised, flat slab over the sand with a sharp edge, possibly a z-fighting or overlap issue.

**4. Likely target:** Room 3373, "Before the Gates of Fornost" (mume key 1685212), with high confidence. The request asks whether the look is "before the bake", which is most likely about the gate and town walls. My confidence in the "unbaked" reading is moderate, since the picture alone cannot confirm the bake state.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The Fornost approach at room 3373 matches the screenshots the reporter means, or the difference is named to the reporter

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1725.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-29

Closed on the user's word, 2026-12-29: probably an older build; not looked at again in the new one.

## Closed by the user, 2026-12-29

> Close all this tickets

Source: Hardening session, answering the list of six. Recorded by 46f91bd7-5e26-53a3-a65b-c0a9a926bf40.
