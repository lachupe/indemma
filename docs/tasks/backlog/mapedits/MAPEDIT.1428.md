---
id: "MAPEDIT.1428"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c2737f8ebc892739c4cce1691868aa18"
requested_at: "2026-12-11T12:16:37Z"
landed: "24d2ebd8d58d 2026-12-12"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1428 — this image on the ceiling is twisted

## Request and captured context

```json
{
  "context": {
    "current_room": "119746",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119746"
  },
  "created_at": "2026-12-11T12:16:37Z",
  "description": "this image on the ceiling is twisted",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 54082,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 311.5,
      "looking_down_degrees": -65.3,
      "position": [
        4864,
        1.14,
        499
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "c2737f8ebc892739c4cce1691868aa18",
  "rooms": [
    {
      "authored": {
        "centre": [
          330,
          -66
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          1.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          330,
          -66,
          0
        ]
      },
      "key": "mume:10014878",
      "map_id": "119746",
      "mmapper_cell": [
        330,
        -66,
        0
      ],
      "name": "By the Dark Altar"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-11T12:16:43.819Z"
  }
}
```

## What the picture shows

1. **View:** The camera looks up at a ceiling from below, heading about 311.5° (northwest), with a 72° field of view. The request's pitch value reads as looking down, but the picture clearly shows the ceiling, so the sign convention is unclear. The viewed room is 119746 "By the Dark Altar", the only captured room.

2. **What is drawn:**
   - **Ceiling:** A domed vault of grey-brown stone blocks in concentric rings that converge on a central point.
   - **Centre:** A round stone rim or shaft opening with black-and-white diagonal stripes inside.
   - **Ornament:** Carved interlaced knotwork bands and sun-like rosettes spread across the dome, curving in arcs.
   - **Lower left:** A large arched edge, probably a doorway or arch, with a carved stone corner or capital at the left edge.
   - **Across the image:** A flat, pale tan diagonal band runs from top centre to bottom right, cutting over the ceiling. It is flat and uniform in colour, unlike the stone.
   - **Lower right:** A dark wall or edge in the corner.

3. **What looks wrong against the request:** The request says the ceiling image is twisted. The knotwork bands and the radial rings bend and converge in a spiral-like way toward the centre, which may be what reads as twisted. I cannot tell from the picture what the correct orientation should be, so the request's intended result is unclear.
   - **Also seen:** The pale diagonal band looks like a grey or tan slab or overlay strip that does not match the stone. The stripe-filled central opening may be a texture or lighting artefact rather than a real grate.

4. **Likely target:** Room 119746 "By the Dark Altar" (medium confidence). Its ceiling texture and any tilted or rotated ceiling piece are the likely subject. I cannot identify any other captured piece.

_Read at intake on 2026-12-11 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1428.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Acceptance 2026-12-17: broken

The user's words (tools/accept.py, 2026-12-17-2232-3.json):

> double ticket, but it is still tiwsted, plus the beam in the middle

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.1240 covers it; this place is in its note of 2026-12-21.

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. fix 36bd310017 (2026-12-19) on main; not provable from data Owed: a picture after the next bake (FIX.1240; 119746:eyes:0:1.2).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
