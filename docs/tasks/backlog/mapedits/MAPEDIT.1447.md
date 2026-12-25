---
id: "MAPEDIT.1447"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c9555d01c7f862d25e6504e084bfc2e2"
requested_at: "2026-12-12T02:18:17Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1447 — the icon also should be bigger. the whole tower with the dome is like 2x my height

## Request and captured context

```json
{
  "context": {
    "current_room": "103154",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "103154"
  },
  "created_at": "2026-12-12T02:18:17Z",
  "description": "the icon also should be bigger. the whole tower with the dome is like 2x my height",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "4379b54355cfab0849d82025f365675ff56024773ce1e650e7f08b1c4215bfae",
    "source": "map"
  },
  "picture": {
    "bytes": 110318,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 75.2,
      "looking_down_degrees": 21.8,
      "position": [
        4761.13,
        9.75,
        626.61
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "c9555d01c7f862d25e6504e084bfc2e2",
  "rooms": [
    {
      "authored": {
        "centre": [
          324,
          -74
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
          324,
          -74,
          1.08058762550354
        ]
      },
      "key": "mume:4403180",
      "map_id": "103154",
      "mmapper_cell": [
        324,
        -74,
        0
      ],
      "name": "Forest by the Temple Wall"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-12T02:18:23.773Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands behind and to the southwest of the scene, looking northeast (heading 75.2°, about east-northeast) and tilted down about 22°. Its height is about 9.75 units. The player stands in the foreground, centre-bottom, inside the viewed room 103154 "Forest by the Temple Wall". The view is a third-person follow view.

**2. What is drawn:**
- **Ground:** Pale, blotchy sand-brown dirt in the foreground, with grey-green grass tufts scattered across it. A lighter grey stone path or patch runs behind the player toward the ruin.
- **Player:** A figure in a brown hooded cloak and boots, holding a small yellow lantern-like object at the hip.
- **Icon:** A thin cyan ring lies on the ground under the player's feet, about 100 px wide. It is the marker the request refers to.
- **Ruin (centre-back, north-east of the player):** A grey stone domed building with arched openings and a collapsed, rubble-filled right side. A tall octagonal tower with columns and a conical cap rises from its left, and a second, smaller dome sits on the right.
- **Trees and plants:** Stylised dark olive canopy trees on the left, bushes and yellow-green shrubs, and dead-looking trunks in the background.
- **Terrain:** A large tan sandstone-like cliff or boulder fills the right edge, with a grassy slope beside it.
- **Labels:** None are drawn in the 3D view.

**3. What looks wrong against the request:**
- **Icon too small:** The cyan ring under the player is the icon. The request says it should be bigger, so it should be enlarged relative to the figure.
- **Tower scale (guess):** The request says the tower with the dome is about twice the player's height. The tower is far behind the player, so the picture cannot confirm the ratio. Its drawn height is roughly 1.5 to 2 times the player's figure, but perspective makes this unreliable.
- **Also seen:** No gaps, floating pieces, or grey slabs stand out. The rubble is dense but reads as intentional.

**4. Likely target:** The request most likely points at the ruined domed tower and the ring icon in room 103154 "Forest by the Temple Wall". I am fairly sure of the room, since it is the viewed room, but less sure that the building belongs to it. No other captured rooms appear in the context.

_Read at intake on 2026-12-12 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1447.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. portal size 1x1 (16 m); East_Priest_Temple is 0.96x0.59x0.88 natural, so about 10 m tall if filled; not proven how it is fitted Owed: a picture after the next bake (look: temple:103154:side:east with the player in view).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
