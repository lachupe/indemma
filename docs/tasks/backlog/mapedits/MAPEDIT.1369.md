---
id: "MAPEDIT.1369"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ad90a935e4cd8f5204b670928180f711"
requested_at: "2026-12-06T17:47:43Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1369 — what is this monolith to the south?

## Request and captured context

```json
{
  "context": {
    "current_room": "15279",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "15279"
  },
  "created_at": "2026-12-06T17:47:43Z",
  "description": "what is this monolith to the south?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 203144,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 342.1,
      "looking_down_degrees": 18.8,
      "position": [
        5620.71,
        124.78,
        1857.57
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "ad90a935e4cd8f5204b670928180f711",
  "rooms": [
    {
      "authored": {
        "centre": [
          377,
          -150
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
          377,
          -150,
          25.8423919677734
        ]
      },
      "key": "mume:16490480",
      "map_id": "15279",
      "mmapper_cell": [
        377,
        -150,
        0
      ],
      "name": "Mountain Trail"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-06T17:47:51.980Z"
  }
}
```

## What the picture shows

**View:** The camera stands on the trail, looking north (heading 342°, so slightly west of north), tilted about 19° down, at a height of about 125 units. The viewed room is Mountain Trail (map id 15279), which is also the current room. The player figure stands on the path with a cyan ring under its feet.

**What is drawn:**
- **Ground:** Reddish-brown dirt path with pale gravel and small stones, patches of grey-white snow or frost, and scattered green grass tufts. The path climbs slightly toward the cliff.
- **Walls:** A tall brown-red rock face fills the background to the north and east, with vertical streaks. A pale cliff edge runs along the far left.
- **South of the player (near camera, slightly left):** A flat, solid black rectangular panel stands upright on the ground, about waist-to-head height on the player. It carries the floating label "looserocks". It has no texture or detail.
- **Props and boulders:** Large pale grey boulders with moss-yellow patches sit at the left foreground and at the bottom centre. A dark mossy rock lies to the right of centre. Pale rocks cluster on the northern slope.
- **Labels:** "The Bruinen" and "Rivendell" float over the distant cliff area. A stack of grey-green stone blocks sits beside "The Bruinen" label.

**What looks wrong against the request:**
- The "monolith to the south" is the black upright panel at the bottom centre, roughly 3 to 4 metres south of the player. It looks like a placeholder or untextured model rather than a stone monolith. Its label "looserocks" suggests it stands for a loose-rocks object instead.
- Also seen: a floating text label "looserocks" beside the panel; floating labels "The Bruinen" and "Rivendell" in the distance; the stacked stone block near "The Bruinen" appears to sit on top of the rock with no clear support.

**Likely target:** Mountain Trail (15279), the viewed and current room. Confidence high for the room. The black panel as the object the request means is a guess (moderate confidence).

_Read at intake on 2026-12-06 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1369.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. south is a secret door with rock cover and rock pieces (FIX.1199) Owed: a picture after the next bake (MAPEDIT_1369:15279:side:south; guard tests/test_face_cover.py).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
