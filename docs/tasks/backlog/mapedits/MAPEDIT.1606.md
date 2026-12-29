---
id: "MAPEDIT.1606"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Ten map edits 1227"
request_id: "089ef6bda3033f49a07d5a3552e9cbbd"
requested_at: "2026-12-29T00:00:45Z"
reporter: "86c4c606"
verification: {"visual": "5137 reads as a long tunnel between 5104 and 5138; every exit still connects."}
topic_plan: "self"
fast_check: "tests of the changed module"
deep_check: "landing gate and pictures after the bake"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
stage: "handed-over"
branch: "mapedit/last-1229@7a0509cf912cc562863f07b941f39402458318de"
worktree: "mume3d-last-mapedits-1229"
stage_note: "handed over for the next bake"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "Ten map edits 1227", "machine": "archalpha", "worktree": "mume3d-last-mapedits-1229", "branch": "mapedit/last-1229@7a0509cf912cc562863f07b941f39402458318de", "started": "2026-12-29T14:21:24Z"}
---

# MAPEDIT.1606 — not so long, is it?

## Request and captured context

```json
{
  "context": {
    "current_room": "5137",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5137"
  },
  "created_at": "2026-12-29T00:00:45Z",
  "description": "not so long, is it?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 142516,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 353.5,
      "looking_down_degrees": 45,
      "position": [
        3828.34,
        39.07,
        995.15
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "089ef6bda3033f49a07d5a3552e9cbbd",
  "rooms": [
    {
      "authored": {
        "centre": [
          265,
          -95
        ],
        "frame": "space:weathertop-2",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:weathertop-2",
        "position": [
          265,
          -95,
          0
        ]
      },
      "key": "mume:10875463",
      "map_id": "5137",
      "mmapper_cell": [
        265,
        -96,
        0
      ],
      "name": "Long Tunnel"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:00:51.625Z"
  }
}
```

## What the picture shows

**1. View:** The camera sits high above the tunnel at about 39 units, tilted 45° down, with a 40° field of view. It faces north, slightly west (heading 353.5°), looking along the passage. The player stands in room 5137, Long Tunnel, near the centre-bottom of the view, between rock walls.

**2. What is drawn:**
- **Ground:** Dark grey-brown chalky floor. A lighter sandy strip runs down the middle toward the player.
- **Walls:** Pale, blocky stone walls form a wide enclosure. Long wall runs run left and right of the view, with a higher wall at the far top-left. Near the player, the corridor is flanked by rough grey rock walls, with one pale block wall on each side.
- **Openings:** A dark recessed panel or window sits in the top-left wall. The far end of the passage is open, leading into darkness.
- **Props:** Scattered brown timber beams lie on the floor in the centre-left and centre. A dark rubble heap sits right of centre.
- **Figures:** The player's figure stands near the centre (about x 960, y 690). A smaller figure or object is lower in the view, below the player.
- **Minimap (top right):** Shows the tunnel as a narrow vertical strip of grey cells with two long orange edge lines running north from the player's white marker.
- **Labels:** The bug report box holds "not so long, is it?". The chat log shows several queued mapedit requests.

**3. What looks wrong against the request:** The request says the tunnel is not as long as it looks. In the 3D view, the passage stretches far north and the minimap shows a long orange-edged strip, so the drawn length seems too great. The room text itself says the length is hard to judge. Exact cause not determined from the picture.

Also seen: the wall blocks near the middle of the view look broken or gapped, and the rock and block walls overlap where they meet. The timber beams look like loose props.

**4. Likely pieces:** Room 5137 Long Tunnel (mume:10875463), most likely. Confidence is high that this is the room concerned, moderate that the issue is its drawn length.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- 5137 reads as a long tunnel between 5104 and 5138; every exit still connects.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1606.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
