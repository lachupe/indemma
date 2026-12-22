---
id: "MAPEDIT.1435"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8888b909358bf9c16411cf8b0aacc180"
requested_at: "2026-12-11T12:20:47Z"
landed: "2e79e0e140bb 2026-12-12"
asked_user: "2026-12-16 2e79e0e140bb 6c3d4f4efab095b0 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
superseded_by: "MAPEDIT.1464"
closed: "2026-12-18"
---

# MAPEDIT.1435 — hmm, i think i didn't get all the models. No windows

## Request and captured context

```json
{
  "context": {
    "current_room": "5625",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5625"
  },
  "created_at": "2026-12-11T12:20:47Z",
  "description": "hmm, i think i didn't get all the models. No windows",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 71888,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 216.5,
      "looking_down_degrees": 20.1,
      "position": [
        4838.29,
        9.07,
        471.37
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "8888b909358bf9c16411cf8b0aacc180",
  "rooms": [
    {
      "authored": {
        "centre": [
          328,
          -65
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          328,
          -65,
          1
        ]
      },
      "key": "mume:7764429",
      "map_id": "5625",
      "mmapper_cell": [
        328,
        -64,
        0
      ],
      "name": "In the Bell-tower"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-11T12:20:53.845Z"
  }
}
```

## What the picture shows

**View:** The camera stands south-west of the room, looking north-east-ish from the south-west corner, which fits the heading of 216.5° (south-west). It is raised about 9 units and tilted down about 20°. The viewed room is 5625, "In the Bell-tower". The player stands near the centre of the floor, with a cyan selection ring under them.

**What is drawn:**
- **Floor:** Large irregular grey-brown flagstones with dark cracks and seams, lit warmly. The lower right foreground shows a curved crack pattern.
- **Far walls:** Two walls meet at a corner in the back centre. Both are rough tan stone with a cap of small crenellation or battlement-like blocks along the top.
- **Back-left wall:** A flat, recessed, dark-brown rectangular panel sits in the upper-middle of the wall. It has no frame, glass or opening.
- **Back-right wall:** A similar flat dark-brown rectangular panel stands on the right, above a low stack of barrels or crates.
- **Props:** A large brown box or chest on the left-middle floor. A stack of wooden barrels or crates against the right wall, with a dark plank on the floor beside it.
- **Figure:** A player character with red hair, facing away from the camera.
- **Labels and marks:** A yellow "Q" on the floor in front of the player, a small white mark near the bottom, and a small arrow-like mark on the floor to the lower right.
- **Foreground:** A dark, sloped, shadowed gap or step at the bottom edge.
- **Top:** Dark sky and distant battlements.

**What looks wrong against the request ("No windows"):**
- The two brown rectangles on the back-left and back-right walls are where windows would sit. They are solid flat panels, not openings or glazed frames. Nothing in the picture shows window geometry.
- Also seen: the dark sloped gap at the bottom edge looks like a missing floor section or an unfinished stair; the flat grey slab on the floor near the barrels looks like a placeholder; the wall caps are cut off where walls meet.

**Likely target:** The back-left and back-right wall panels in room 5625 (In the Bell-tower). I am fairly confident about the panels, since they sit where windows would be. I am less sure whether the foreground gap is related to the request.

_Read at intake on 2026-12-11 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1435.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Model plan (2026-12-11)

- Thing: `module:numenorean-wall-window`
- Classification: ALREADY-WANTED
- Place: map room 5625 In the Bell-tower (the Old East Road), four windows, one each side
- Culture: Dunedain / Numenorean (the Last Bridge fort bell-tower)
- Tone: old stone, gloomy, weathered
- Existing models checked: request list row module:numenorean-wall-window (requested 2026-12-01, MAPEDIT.1180 named; 5625 is its first room); numenorean wall kit installed
- Verdict: Row exists; MAPEDIT.1435 (a P1 ticket) added and the row raised from P2 to P1.
- Importance: P1

Waits on model: module:numenorean-wall-window

## Superseded 2026-12-17 by MAPEDIT.1464

A fresh request on the same room (MAPEDIT.1464, 2026-12-17) carries its ask; the page shows the new one only (FIX.791 step 6).
