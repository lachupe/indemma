---
id: "MAPEDIT.1402"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7136b52b3fc85d6ed10d88d2de9b52e9"
requested_at: "2026-12-08T21:45:41Z"
implementers: ["7c793ce7-41c9-401c-8ca6-f2166bce699f", "mapedit-1402"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1402 — exit south is completelly NOT drawn, even though it is there. may be without the wall,s but at least

## Request and captured context

```json
{
  "context": {
    "current_room": "9211",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9211"
  },
  "created_at": "2026-12-08T21:45:41Z",
  "description": "exit south is completelly NOT drawn, even though it is there. may be without the wall,s but at least the door is present",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 53720,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 349.2,
      "looking_down_degrees": 44.6,
      "position": [
        7265.68,
        17.24,
        478.64
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "7136b52b3fc85d6ed10d88d2de9b52e9",
  "rooms": [
    {
      "authored": {
        "centre": [
          480,
          -64
        ],
        "frame": "space:inside-the-belly-of-an-old-tree",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "",
        "position": [
          480,
          -64,
          1.75271737575531
        ]
      },
      "key": "mume:14160215",
      "map_id": "9211",
      "mmapper_cell": [
        480,
        -64,
        1
      ],
      "name": "Inside the Belly of an Old Tree"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T21:45:47.818Z"
  }
}
```

## What the picture shows

**View:** The camera sits high above the room, looking north (heading 349.2°) and tilted down about 45°. The viewed room is 9211, "Inside the Belly of an Old Tree." The player figure stands near the centre of the room with a cyan ring under it, which marks the current position.

**What is drawn:**
- **Ground:** A flat, dark olive-brown floor fills the room. Pale dashed white lines mark edges and boundaries. One dashed line runs across the lower middle, and another runs along the near (bottom) edge of the floor.
- **West (left of view):** A tall dark-brown wooden wall runs diagonally from the far corner down to the near left. It has vertical planks and dark beams.
- **East (right of view):** A second tall wooden wall stands near the right side, running roughly north–south. It is narrower and extends down to the near edge.
- **North (far):** Dark, murky water or dark terrain surrounds the far side. There is a small tan block near the left wall with a yellow move-style gizmo beside it.
- **South (near, bottom of view):** Nothing is drawn here. The floor runs straight to the bottom edge, with no wall, door, opening, or frame. Only the dashed boundary line marks the edge.
- **Other:** Grass tufts, rocks, and a bush appear outside the room at the lower left and lower right.

**What looks wrong against the request:**
- The south exit, which is at the near (bottom) edge of the room, has no door or opening drawn. The request says the door should at least be present, even if the walls are missing. Here the door is absent, and the edge is just open ground with a dashed line.

**Also seen:**
- The east wall looks like it stops short of the near edge, and the west wall is set at an angle, so the room outline looks uneven.
- The yellow gizmo and tan block near the west wall look like editor handles, not map geometry.

**Likely target:** Room 9211, "Inside the Belly of an Old Tree," the south edge. I'm fairly confident (about 75%), because the viewed room matches the camera and the missing piece is at the near edge.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1402.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.1193 covers it; this place is in its note of 2026-12-21.

## Session 2026-12-23

Cause (code and today's way row; no picture): on 12-08 the door leaf hung only on the 9083 face, so from inside the tree 9211 south was an empty window; fixed by 29f2888566 (12-09, on main), rule test way_object_rows_smoke. Now: drystone course with a gap, two posts, thicket door; on the camera's near side they fade like walls (ADR 0311). FIX.1193 is not the cause. No code change (branch at 240a21927b). Views to close it: m1402:9211:side:south, m1402in:9211:eyes:180.

## Status 2026-12-23

Worked on today, see the outcome noted above. Owed: a picture after the next bake.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
