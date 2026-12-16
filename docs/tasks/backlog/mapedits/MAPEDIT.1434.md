---
id: "MAPEDIT.1434"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f29c3bb6a1c5482bb3ab48685f1df908"
requested_at: "2026-12-11T12:20:13Z"
landed: "2e79e0e140bb 2026-12-12"
asked_user: "2026-12-16 2e79e0e140bb f0cde1d1d25b5965 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.1434 — there is the floot tile change? the plates?

## Request and captured context

```json
{
  "context": {
    "current_room": "5610",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5610"
  },
  "created_at": "2026-12-11T12:20:13Z",
  "description": "there is the floot tile change? the plates?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 81950,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 82.1,
      "looking_down_degrees": 14.3,
      "position": [
        4824.45,
        -5.78,
        497.47
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "f29c3bb6a1c5482bb3ab48685f1df908",
  "rooms": [
    {
      "authored": {
        "centre": [
          328,
          -66
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          1,
          1
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          328,
          -66,
          -2
        ]
      },
      "key": "mume:10885553",
      "map_id": "5610",
      "mmapper_cell": [
        331,
        -70,
        0
      ],
      "name": "Underground Crypt"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-11T12:20:19.546Z"
  }
}
```

## What the picture shows

**View:** The camera stands above and behind the player, looking roughly east (heading 82°, so slightly north of east), tilted about 14° down. The player stands near the centre of the view, on the floor of room 5610, Underground Crypt, which is also the viewed and current room. A cyan ring marks the player's position on the ground.

**What is drawn:**
- **Ground:** Uniform brown, earthy, rough-textured floor. Darker patches and small dark rocks are scattered across it, mostly toward the lower left and right. No plates, tile seams, or colour changes are visible in the floor.
- **Far side (east):** A rising dark-grey rock wall with a curved, eroded face and some ochre-stained hollows.
- **Left of view (north):** A tall, dark-grey stone pillar or block in the left foreground, and a squat dark block with lighter edges next to it. Further back, a tall dark block sits on a raised rock ledge in the upper left.
- **Right of view (south):** A stacked pale-grey block, two stone blocks, and a short pillar on a raised dais in the right distance. A dark slab lies at the bottom right corner.
- **Upper area:** Several tall grey pillars or slabs stand on the upper rock ledges, partly cut off by the top edge of the frame.
- **Figure:** The player: a figure with red-brown hair in dark clothing.
- **Labels:** A small yellow "W" floats above and right of the player, probably a direction or exit marker (a guess).

**What looks wrong against the request:** The request asks about a floor tile change or plates. None are visible in the picture; the floor reads as one continuous earth texture around the player. If plates exist, they are not drawn in this view.

**Also seen:**
- Tall pillars and blocks at the top edge are cut off by the frame.
- A dark slab at the bottom right corner looks like a floating or partly visible piece.
- Dark rocks on the floor could be mistaken for plate-like pieces.

**Likely target:** Room 5610, Underground Crypt (map id 5610), is the only captured room and the viewed room. I am confident about the room, but the picture does not show the plates or tile change the request describes, so the target piece is uncertain.

_Read at intake on 2026-12-11 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1434.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Answer

2026-12-11, answered from the repo; no picture was checked unless a line says so.

- Room 5610 "Underground Crypt" (the Old East Road, CAVERN): "Ornamented panels in the floor mark the places where slabs of stone were cut out ... for coffins".
- data/overlays/readings_materials.json for it: culture mannish ("the crypt panels", stated), roof stone, no floor material, so the floor stays cave earth. The intake picture shows no plates.
- Reply: no floor tile change is drawn today, only a reading that the crypt is built. No coffin-slab or floor-panel piece exists in data/props for cave floors (only dwarven tomb coffins).
