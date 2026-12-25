---
id: "MAPEDIT.1403"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "01e0e776f70495badc3046ad64a9e80b"
requested_at: "2026-12-08T21:47:02Z"
landed: "62ba87491e16 2026-12-09"
implementers: ["33677f42-2ced-4501-9766-3a1a2a0fdd44", "mapedit-1403"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1403 — this exit north is problematic to recognise from south. 9209 should not draw any walls for open exit

## Request and captured context

```json
{
  "context": {
    "current_room": "9093",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9093"
  },
  "created_at": "2026-12-08T21:47:02Z",
  "description": "this exit north is problematic to recognise from south. 9209 should not draw any walls for open exit at all. This should be almost default rule for miniatures open exit to the big world side",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 272718,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 349.2,
      "looking_down_degrees": 44.6,
      "position": [
        7251.83,
        32.42,
        449.17
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "01e0e776f70495badc3046ad64a9e80b",
  "rooms": [
    {
      "authored": {
        "centre": [
          479,
          -62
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
          479,
          -62,
          2.48811149597168
        ]
      },
      "key": "mume:2695525",
      "map_id": "9093",
      "mmapper_cell": [
        479,
        -62,
        0
      ],
      "name": "A Small Obliterated House"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T21:47:08.925Z"
  }
}
```

## What the picture shows

**View**

The camera is high and looks north, slightly west (heading 349.2°), tilted about 45° down. The viewed room is 9093, "A Small Obliterated House". The cyan ring on the ground near the lower centre is probably the player or selection marker, so the player likely stands in or near 9093 on the south side of the scene.

**What is drawn**

- **Ground:** Tan-grey dirt with scattered pebbles, tufts of grass and dark patches. A greener grassy area lies to the left (west), and a darker grey zone to the far upper right.
- **Courtyard (north-centre):** A flat sandy enclosure with a low rubble wall along its south edge. The wall has broken gaps near the centre and right. A thinner wall runs along its west side and another along its east side.
- **Wall gaps:** Visible openings in the south rubble wall, about one-third and two-thirds across.
- **Buildings:** A damaged log cabin stands on the north side of the courtyard. A thatched or straw heap sits south of the wall, near the centre.
- **Props:** A stone pillar stands outside the west wall, a small circular ring/well pad sits in the courtyard, a small post or lantern stands mid-courtyard, and a stacked hay bale is at lower right. Scattered grey slabs and rubble are across the ground.
- **Figures:** A brown humanoid figure stands near the cyan ring.

**What looks wrong against the request**

- The request concerns room 9209 (north exit, open to the big world). It is not among the captured rooms, so the picture cannot show it directly.
- In this picture the rubble wall with gaps and the courtyard walls are drawn across the north side of the view, where an open exit would be expected. Guess: these walls belong to the exit area the request describes.
- Also seen: grey slabs floating on the ground, scattered loose rubble, and wall pieces that appear to stop short of their corners.

**Likely target**

- The request most likely points at room 9209, which is not captured. I am not sure of this.
- For the captured room, 9093 "A Small Obliterated House" (map id 9093) is the viewed room, with moderate confidence. The south wall pieces near the courtyard are the most likely culprits.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1403.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Acceptance 2026-12-17: broken

The user's words (tools/accept.py, 2026-12-17-2218-2.json):

> Still exactly the same

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.1193 covers it; this place is in its note of 2026-12-21.

## Session 2026-12-23

Already met in data, not yet seen in a picture. The user's 'Still exactly the same' (2026-12-17) predates 68b75c5fe9 (2026-12-22, FIX.1193, on main): an open way out of a miniature lays no wall or hedge beside it. Release world baked 2026-12-23 12:30: side_pieces holds 9093:north|9209:south 'open' with 0 pieces; the way row is a leafless portal, which way_object.gd frame_node draws nothing for. Nearest miniature pieces: 9208:south starts x 7667.3, 9210:south ends x 7660.8, both outside the 2.4 m way. No code change. Views: m1403:9093:side:north and m1403o:9093:orbit:0:0.78:30.

## Status 2026-12-23

Worked on today, see the outcome noted above. Owed: a picture after the next bake.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
