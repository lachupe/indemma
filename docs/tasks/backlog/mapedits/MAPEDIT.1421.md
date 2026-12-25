---
id: "MAPEDIT.1421"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7d5df614d6d2cb9caa5740b405bd0697"
requested_at: "2026-12-09T23:26:06Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1421 — and looks like this from the inside

## Request and captured context

```json
{
  "context": {
    "current_room": "1020",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1020"
  },
  "created_at": "2026-12-09T23:26:06Z",
  "description": "and looks like this from the inside",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 83792,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 166.3,
      "looking_down_degrees": -17.7,
      "position": [
        691,
        3.94,
        544
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "7d5df614d6d2cb9caa5740b405bd0697",
  "rooms": [
    {
      "authored": {
        "centre": [
          69,
          -69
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
          69,
          -69,
          0.59718918800354
        ]
      },
      "key": "mume:7295594",
      "map_id": "1020",
      "mmapper_cell": [
        69,
        -69,
        0
      ],
      "name": "Old Ruins"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-09T23:26:12.789Z"
  }
}
```

## What the picture shows

**View:** The camera stands at about (691, 3.9, 544) and looks roughly south-southeast (heading 166.3°), tilted about 18° down, with a 72° field of view. It appears to be inside or at the edge of Old Ruins (1020), the viewed and current room.

**What is drawn:**
- **Ground:** Pale sandy-tan terrain fills the lower half and runs to the horizon, with scattered grass tufts (dark green and yellow), small grey stones and low dark shrubs.
- **Ceiling/roof:** Large tan-grey slabs hang across the upper left and the upper right, tilted at odd angles and not sitting on any walls. Sky shows through between them.
- **Walls/pillars:** Dark grey vertical slabs and posts stand on the left, one running from the ground up into the ceiling slab. Right of centre, a dark pillar stands in the mid-distance. Several dark slanted shards stand near the ground in the foreground.
- **Rubble:** Broken grey-tan rock chunks lie on the ground in the foreground and at the right, and a cluster of small shards hangs in the upper centre.
- **Distance:** A sandy hill with boulders and trees sits on the left. A low grey stone wall stands in the middle distance. A dark green flat bar sits on posts at the right-centre, and a rocky outcrop with bushes is at the right edge.
- **Labels:** None visible.

**What looks wrong against the request ("looks like this from the inside"):** The ceiling slabs float above the ground without enclosing walls, and the wall pieces are shattered into shards at the ground and in the air. The room's interior therefore reads as open to the sky and to the outside terrain. If the request expects a closed ruined interior, the roof and walls should sit on the floor and enclose the view.

**Also seen:** Floating roof pieces; wall shards hovering or sunk into the ground; a dark green slab balanced on posts; no visible doors or exits.

**Likely target:** Old Ruins (map id 1020). Confidence is moderate, since the picture alone does not confirm which room pieces are involved.

_Read at intake on 2026-12-10 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1421.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. 1020 is a ruined house-kit model (front/back/right open, sky open); no 1221 change and no ticket owns it Owed: a picture after the next bake (look: 1020 eyes view; if roof slabs still float, a house-kit fix ticket).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
