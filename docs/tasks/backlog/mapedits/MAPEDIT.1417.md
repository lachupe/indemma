---
id: "MAPEDIT.1417"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "392021a8a3ce7d20c32653d18aa05700"
requested_at: "2026-12-09T23:24:05Z"
landed: "9785608c9fbf 2026-12-10"
asked_user: "2026-12-16 9785608c9fbf e508b853d214ce57 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.1417 — exit out of the cave is full solid, there should be opening out

## Request and captured context

```json
{
  "context": {
    "current_room": "986",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "986"
  },
  "created_at": "2026-12-09T23:24:05Z",
  "description": "exit out of the cave is full solid, there should be opening out",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 33038,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 91.7,
      "looking_down_degrees": -15,
      "position": [
        675,
        1.14,
        592
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "392021a8a3ce7d20c32653d18aa05700",
  "rooms": [
    {
      "authored": {
        "centre": [
          68,
          -72
        ],
        "frame": "space:hidden-tunnel-2",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:hidden-tunnel-2",
        "position": [
          68,
          -72,
          0
        ]
      },
      "key": "mume:14223025",
      "map_id": "986",
      "mmapper_cell": [
        68,
        -72,
        0
      ],
      "name": "A Damp Cave"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-09T23:25:13.137Z"
  }
}
```

## What the picture shows

**View:** The camera stands inside room 986, "A Damp Cave", at about 1 unit above the floor (low, near ground level). It looks east (heading 91.7°, close to 90) and tilts down about 15°. The field of view is 72°.

**What is drawn:**
- **Ahead (east, far):** a flat, dark, rough rock wall with scattered dark pebbles and small stones across its face, filling the gap between the side walls. It is closed; no opening, doorway or passage is visible.
- **Left (north, near to far):** a large rough rock wall, mostly in shadow, with pebbles and small stones along its lower-left edge.
- **Right (south, near to far):** a tall rough rock wall with a glossy, wet-looking surface and a vertical crack or seam near the right edge.
- **Above:** dark rock ceiling, closing the passage top.
- **Floor (below, near):** a flat, dark stone floor. Near the far wall it has a slightly raised or lighter ledge edge.
- **Labels, figures, stairs, water, doors:** none visible.

**What looks wrong against the request:** The request says the exit out of the cave is solid and should be an opening. In this view, the eastward passage ends in a solid rock wall directly ahead. The side walls converge into it, so the way east appears closed. Expected: an open gap in that far wall leading out of the cave.

**Also seen:** The floor-to-wall junction at the far end has a slight step or lighter edge, which may be a seam where geometry meets. The far wall shows no arrow or exit marker.

**Likely target:** Room 986 "A Damp Cave" (map id 986), the viewed and current room, whose eastern exit is the blocked one. Confidence: moderate. The picture shows the east side closed, which matches the request, but the picture alone cannot confirm which exit the player means or which exit is meant to be open.

_Read at intake on 2026-12-10 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1417.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Fixed 2026-12-10

fix/cave-way-out (landed in pkg17b, 763dcacc8d): bake/frame_land.py frame_ways_out() is the one owner of the ways out of a frame, each with an outside cell; the shell opens them and the game reads FrameLandFile.way_out_cells(), so the cave mouth at 986 opens onto the land instead of rock. Hidden ways out stay closed (FIX.1041).
