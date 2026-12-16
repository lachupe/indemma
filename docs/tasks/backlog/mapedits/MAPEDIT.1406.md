---
id: "MAPEDIT.1406"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "00c3969e5e9295a8c32846b819b809fe"
requested_at: "2026-12-08T21:50:46Z"
landed: "62ba87491e16 2026-12-09"
asked_user: "2026-12-16 62ba87491e16 67fecc91703d9e4f the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.1406 — huge door west. would be ok, but it doesnt even open

## Request and captured context

```json
{
  "context": {
    "current_room": "117114",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117114"
  },
  "created_at": "2026-12-08T21:50:46Z",
  "description": "huge door west. would be ok, but it doesnt even open",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 254694,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 353.6,
      "looking_down_degrees": 27.4,
      "position": [
        3143.84,
        20,
        89.45
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "00c3969e5e9295a8c32846b819b809fe",
  "rooms": [
    {
      "authored": {
        "centre": [
          222.5,
          -39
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
          222,
          -39,
          1.30731999874115
        ]
      },
      "key": "mume:16503319",
      "map_id": "117114",
      "mmapper_cell": [
        223,
        -39,
        0
      ],
      "name": "Edge of the Brush"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T21:50:57.871Z"
  }
}
```

## What the picture shows

**View:** The camera is about 20 units up, looking almost due north (heading 353.6°) and tilted down about 27°. The player's figure with a cyan ring stands near the bottom centre, which suggests the viewed room, Edge of the Brush (117114), is where the figure stands. The captured display position (222, -39) does not match the camera position in the request, so the room link is only probable.

**What is drawn:**
- **North (far, centre):** A large arched stone door set into a grey rock wall with a flat top, above a dark teal pond. It is closed, with no visible opening or swung leaf.
- **North-east:** Rock outcrops and low rounded boulders along the pond edge. A dark vertical post stands at the top right of the pond.
- **West (left, near):** A dark cave mouth cut into a tan rock bank, with grey faceted pillar-like rock blocks standing in front of it.
- **East (right):** Dense olive shrubs and a bush cluster.
- **South (foreground):** Pale dusty ground with a faint track. A small dark flat slab lies left of centre. Dark olive brush covers the lower right, with a dithered, hard-edged patch.
- **Ground:** Pale tan to grey-brown throughout.

**What looks wrong against the request:**
- The request says the huge door is to the **west**. In the picture, the arched door is straight ahead to the north, across the pond. The west side holds a cave opening, not a door. The door may belong on the west exit, or the cave may be the intended west opening.
- The door is a static closed mesh with no open state, which fits "it doesn't even open".
- Also seen: a cyan arrow floats over the pond's east edge (an exit or marker arrow, possibly), the grey rock blocks in front of the cave look like clipped or overlapping meshes, and the dithered olive patch in the lower right looks like a cut-off terrain edge.

**Likely target:** Edge of the Brush, map id 117114 (viewed and current room). I'm fairly sure it is the room in question, since the figure stands there. I'm less sure which piece is meant: the door or the cave. The "west" wording points to the cave, but the arched door is the one described as "huge".

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1406.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
