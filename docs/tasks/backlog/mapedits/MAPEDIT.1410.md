---
id: "MAPEDIT.1410"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "39ce63726f2415b135e3abf8602d7b84"
requested_at: "2026-12-08T22:03:10Z"
landed: "62ba87491e16 2026-12-09"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1410 — wtf is this quare block again? The door is stickywebs

## Request and captured context

```json
{
  "context": {
    "current_room": "106590",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "106590"
  },
  "created_at": "2026-12-08T22:03:10Z",
  "description": "wtf is this quare block again? The door is stickywebs",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 115190,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 112.3,
      "looking_down_degrees": -0.5,
      "position": [
        8000,
        6.15,
        909
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "39ce63726f2415b135e3abf8602d7b84",
  "rooms": [
    {
      "authored": {
        "centre": [
          526,
          -92
        ],
        "frame": "space:inside-a-dark-trunk",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:inside-a-dark-trunk",
        "position": [
          526,
          -92,
          1
        ]
      },
      "key": "mume:11763662",
      "map_id": "106590",
      "mmapper_cell": [
        527,
        -95,
        0
      ],
      "name": "Confusion of Webs"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T22:03:17.380Z"
  }
}
```

## What the picture shows

**View:** The camera stands at about 6 units high, near the floor, looking nearly level (-0.5°) along heading 112.3°, roughly east-southeast. The viewed room is 106590, "Confusion of Webs," inside the dark trunk space. The player is most likely standing in that room, facing its east-southeast side.

**What is drawn:**
- **Ground:** Rough, brown-grey root or bark-like terrain with dark crack lines, curving across the foreground.
- **Walls:** Both sides are tall walls with a fine, stringy beige web texture, leaning inward and rising out of frame.
- **Centre, ahead:** A flat, dark brown rectangular block or slab, about 2 units thick, standing on the ground. It has a dark vertical edge on its left side. Its face is plain brown with no web texture.
- **Behind and left of the block:** A grey-brown surface and a small dark gap between the block and the left wall.
- **Above the block:** Blue sky shows between the wall tops, so the block's top edge sits below the ceiling line.
- **Right edge:** A dark recess in the far right wall and a tiny yellow point, possibly a light or marker (unclear).

**What looks wrong against the request:**
- The request says the door is "stickywebs," but the block in the centre is a solid, untextured dark slab. It should carry the same sticky-web texture as the surrounding walls, so it reads as a web-covered door (per the request; I don't know the exact intended texture).
- Also seen: sky shows above the block, so it does not close the opening up to the wall tops. The block also looks like a separate piece floating against the wall with a gap beside it on the left.
- Also seen: a dark recess at the far right and an unexplained yellow point.

**Likely target:** The block is most likely the door piece in room 106590, since it is the only captured room and it is the viewed room. I am fairly confident (about 70%) that the block is the door the user means. I cannot say which exit direction it belongs to from this picture alone; that is a guess.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1410.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Acceptance 2026-12-17: broken

The user's words (tools/accept.py, 2026-12-17-2222.json):

> Still exactly the same

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.1199 covers it; this place is in its note of 2026-12-21.

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. 106590 E: leaf cloth 4.0x4.4 (webs) with shell cover while unfound; landed ece4ca4536 after the words Owed: a picture after the next bake (FIX.1199; m1410:106590:side:east).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
