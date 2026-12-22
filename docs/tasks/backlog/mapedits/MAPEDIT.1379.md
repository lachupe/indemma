---
id: "MAPEDIT.1379"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e1e9617c856b9ef5608e7c23c12bdc47"
requested_at: "2026-12-08T21:01:13Z"
closed: "2026-12-11"
---

# MAPEDIT.1379 — would be nice to see the stairwell going down, not just the tip of it

## Request and captured context

```json
{
  "context": {
    "current_room": "5614",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5614"
  },
  "created_at": "2026-12-08T21:01:13Z",
  "description": "would be nice to see the stairwell going down, not just the tip of it",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 80764,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 356.4,
      "looking_down_degrees": 34.6,
      "position": [
        4832.48,
        3.16,
        489.86
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "e1e9617c856b9ef5608e7c23c12bdc47",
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
        "storey": -1
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          328,
          -65,
          -1
        ]
      },
      "key": "mume:4836906",
      "map_id": "5614",
      "mmapper_cell": [
        328,
        -66,
        0
      ],
      "name": "Winding Stairwell"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T21:01:23.526Z"
  }
}
```

## What the picture shows

1. **View:** The camera looks roughly north (heading 356.4°) from about 3 m up, tilted about 35° down, so the floor and the far wall are both visible. The viewed room is 5614 "Winding Stairwell". The player figure stands near the bottom centre, with a cyan selection ring under its feet.

2. **What is drawn:**
   - **Ground:** brown rough rock or dirt across the whole floor.
   - **Walls:** a curved rock chamber wall on the far (north), left (west) and right (east) sides, with a dark ceiling above.
   - **Stairs:** a wooden spiral staircase at the upper right, north-east of the player. Only its top section shows: a central post and a few treads fanning out at the top, ending in a short stub near the floor at about mid-right. The lower flight that should descend is not drawn.
   - **Floor opening (left, west):** a flat, dark, grey-green slab-like patch with a small dark dot in the middle. It looks like a sunken or recessed pit where the stairs should go down.
   - **Exit arrows:** a down arrow over the dark patch on the left, and an up arrow with a flat arrow beside the stair post on the right.
   - **Label:** "A Chamber in the Rock, 1 storey down" floats above the dark patch. This is the name of the room below, not of 5614.

3. **Against the request:** The request wants the whole stairwell going down, but only the top of the stairs is drawn, near the up arrow. The down stairs are missing, and the dark patch on the west stands in for the descent.
   - **Also seen:** the dark grey-green slab is a flat, possibly sunken plane that looks like a placeholder. The arrows are floating markers standing for exits.

4. **Likely target:** Room 5614 "Winding Stairwell" (map id 5614), which is both the viewed and the current room. Confidence is high for the room. The dark patch at the west is the likely piece that needs the downward stair geometry. This is an inference from the picture, not a certainty.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1379.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
