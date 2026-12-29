---
id: "MAPEDIT.1745"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"
request_id: "ba49a8d648f5d69e12e7b61a92160000"
requested_at: "2026-12-29T15:48:35Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "The land north of the reported room joins without a break"}
topic_plan: "self"
fast_check: "test_trunk_hollow.py"
deep_check: "picture of the reported view on the new bake"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "3fb26f34a68f", "verdict": "land", "check": ["test_trunk_hollow.py"], "remaining": "pictures after the next bake", "source": "storage/tmp/hardening/review-map.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
stage: "handed-over"
branch: "fix/reports-map-1229@3fb26f34a68f48d5fec0733039758a5251b46dd3"
worktree: "mume3d-h1639"
assignment: {"session": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "name": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "machine": "archalpha", "worktree": "mume3d-h1639", "branch": "fix/reports-map-1229@3fb26f34a68f48d5fec0733039758a5251b46dd3", "started": "2026-12-29T19:30:43Z"}
---

# MAPEDIT.1745 — this north terrain is broken.

## Request and captured context

```json
{
  "context": {
    "current_room": "1891",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1891"
  },
  "created_at": "2026-12-29T15:48:35Z",
  "description": "this north terrain is broken.",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 191672,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        1888,
        57.97,
        864.88
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "ba49a8d648f5d69e12e7b61a92160000",
  "rooms": [
    {
      "authored": {
        "centre": [
          144,
          -86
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
          144,
          -86,
          0.83623468875885
        ]
      },
      "key": "mume:13924857",
      "map_id": "1891",
      "mmapper_cell": [
        144,
        -86,
        0
      ],
      "name": "The East Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T15:48:41.946Z"
  }
}
```

## What the picture shows

**View**
The camera stands high above The East Road (room 1891, also the current and viewed room), looking straight north (heading 0) and tilted about 46° down. North is up on the picture. The room sits in the middle of the view, with the north side toward the top.

**What is drawn**
- **Centre (viewed room):** a flat, grey-green ground patch with a gnarled dead tree stump near its middle. Its edges are lined with bushes and small trees on the east and west sides.
- **North (far, top of view):** a hedge or dark-green tree line runs east-west across the top middle, with a low wall or fence beneath it. Above that is a large grey-stone slab, roughly rectangular, partly covered by yellow-green trees.
- **Northeast and northwest:** a few scattered bushes and dry shrubs on open grass. A striped, ploughed-looking field lies top right.
- **West (left):** a row of orange fence segments runs east-west across the lower left, and a second orange fence sits just right of centre near the bottom.
- **East and south:** dirt roads curve across the lower right and bottom. Bushes and trees line both sides.
- **Labels:** none drawn in the 3D view. The minimap at top right is UI, not part of the scene.

**What looks wrong**
- The request says the **north terrain** is broken. The grey stone slab north of the hedge (top centre, around the upper third of the view) looks like a flat grey block sitting over the trees, not like ground. It should be natural terrain matching the grass around it.
- The hedge-and-wall strip across the north edge of the centre patch looks cut off at its ends and may not join the terrain on either side.
- **Also seen:** the orange fence segments stop abruptly with no clear post or gate at their ends; the grey centre patch looks like a flat slab rather than ground, possibly sunk or raised relative to the grass.

**Likely target**
Most likely room 1891, The East Road, and specifically the terrain on its north side (the grey slab and hedge area). Confidence is moderate: the picture shows only this one captured room, so the northern neighbour is not identified.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The land north of the reported room joins without a break

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1745.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-29 · 3fb26f34a68f · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 3fb26f34a68f
- verdict: land
- check: test_trunk_hollow.py
- remaining: pictures after the next bake
- source: storage/tmp/hardening/review-map.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40
