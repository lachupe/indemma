---
id: "MAPEDIT.1413"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6c020847d8ed534a0d0682da443dfda2"
requested_at: "2026-12-08T22:06:11Z"
landed: "62ba87491e16 2026-12-09"
asked_user: "2026-12-16 62ba87491e16 a3aa247ad08e7913 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
closed: "2026-12-18"
---

# MAPEDIT.1413 — but when i move west, the door disappears

## Request and captured context

```json
{
  "context": {
    "current_room": "2428",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "2428"
  },
  "created_at": "2026-12-08T22:06:11Z",
  "description": "but when i move west, the door disappears",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 281300,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 359.6,
      "looking_down_degrees": 33.9,
      "position": [
        2177.87,
        6.28,
        667.48
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "6c020847d8ed534a0d0682da443dfda2",
  "rooms": [
    {
      "authored": {
        "centre": [
          160,
          -62
        ],
        "frame": "space:small-street",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          162,
          -76,
          0.540978252887726
        ]
      },
      "key": "mume:8135276",
      "map_id": "2428",
      "mmapper_cell": [
        160,
        -62,
        0
      ],
      "name": "Small Street"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T22:06:18.423Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading about 0°) from a high, tilted position, looking down about 34°. The viewed room is Small Street (map id 2428), and the player's figure stands in the open ground in the centre of the view, marked by a cyan ring.

**What is drawn:**
- **Ground:** Pale green-grey grass covers the whole scene, with a darker dirt patch in the lower centre. A low wooden fence with thorny posts runs along the bottom edge and up the left side.
- **North (far):** Three hobbit-style dwellings with thatched roofs stand in a row. The left one has a dark arched opening with no visible door panel. The middle one has a round wooden door set in stone, with a chimney. The right one has round windows and a partly hidden door panel at its left end.
- **North-west (far left):** A low line of crenellated stone wall pieces with gaps between them, plus a boulder bank along the top edge.
- **Centre-right, near the houses:** A small wooden box or stand with a dark opening.
- **West (left, near):** A broken wooden signboard on a post.

**What looks wrong against the request:** The request says the door disappears when moving west. The left dwelling's arched entrance is an open dark hole with no door, which may be the doorway that vanishes. I cannot tell from the picture which exit leads west, so this is a guess.

**Also seen:** The stone wall pieces on the left look disconnected and partly floating over the ground. The small wooden box in the centre has no clear exit link. The pale band across the bottom may be a path or boundary edge.

**Likely target:** Small Street (2428) is the only captured room, and it is almost certainly the room in question. I am fairly sure of that. Which door or exit is missing is uncertain and needs confirmation from the room's west exit data.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1413.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Acceptance 2026-12-17: done

The user's words (tools/accept.py, 2026-12-17-2223-2.json):

> Its s
