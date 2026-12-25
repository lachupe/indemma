---
id: "MAPEDIT.1392"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b8f9142431387d80559ea79edb957dc6"
requested_at: "2026-12-08T21:30:31Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1392 — down and east (east??) arrows cross. The exit down is missing

## Request and captured context

```json
{
  "context": {
    "current_room": "6859",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "6859"
  },
  "created_at": "2026-12-08T21:30:31Z",
  "description": "down and east (east??) arrows cross. The exit down is missing",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 25592,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 6,
      "looking_down_degrees": 43.3,
      "position": [
        5342.7,
        20.16,
        99.3
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "b8f9142431387d80559ea79edb957dc6",
  "rooms": [
    {
      "authored": {
        "centre": [
          360,
          -40
        ],
        "frame": "space:the-troll-warrens",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-troll-warrens",
        "position": [
          360,
          -40,
          0
        ]
      },
      "key": "mume:656490",
      "map_id": "6859",
      "mmapper_cell": [
        360,
        -40,
        0
      ],
      "name": "Hidden Burrow"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T21:30:42.572Z"
  }
}
```

## What the picture shows

**View:** The camera is high and tilted about 43° down, looking roughly north (heading 6°). The viewed room is Hidden Burrow (map id 6859), and the player stands in it, near the room's centre-left.

**What is drawn:**
- **Ground:** A dark brown, uneven stone or earth floor fills most of the frame. It is lit only faintly around the player.
- **Walls:** Rock walls form a rough rectangle. The north (far) wall curves along the top, the west (left) wall runs down the left edge, and the south (near) wall lies at the bottom.
- **East (right) side:** A gap in the rock wall, with two dark vertical slabs standing in it. They look like a doorway or passage frame, not a finished door.
- **Props and markers:** A small dark figure (the player) sits at centre-left inside a cyan ring. Near the centre-top, a yellow down-arrow sits directly above a pale east-pointing arrow, and they overlap. A small yellow arrow also sits beside the player.
- **Outside the room:** Grey, unlit void fills the top-left, left and bottom-left corners. Faint dashed white lines appear at the top-right, left and far right edges.

**What looks wrong against the request:**
- The request says the down exit is missing. No hole, stairs or floor marking is visible in the room that would show a down exit. The down arrow exists but sits on top of the east arrow, so the two cross and hide each other.
- The request asks whether the arrows cross ("east??"). In the picture they do: the down and east arrows occupy almost the same spot.

**Also seen:**
- Grey void areas and dashed white edge lines outside the room.
- Two dark slabs in the east opening, which may be overlapping or misplaced wall pieces.

**Likely target:** Hidden Burrow (6859). I am fairly confident (about 75%), since it is the only captured room and it is the viewed and current room. The overlapping down and east arrows in the centre are the most likely subject of the request. The exact fault cannot be confirmed from the image alone.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1392.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Status 2026-12-23

Checked in the baked data of today: it looks met. down is a 2x2 hole at (4.1,4.1) with arrow false; east is its own door Owed: a picture after the next bake (guard: none).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
