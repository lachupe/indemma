---
id: "MAPEDIT.1612"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Ten map edits 1227"
request_id: "1816362f94370459f25b36b14bd6316e"
requested_at: "2026-12-28T23:57:41Z"
reporter: "86c4c606"
verification: {"visual": "117627 shows a dock over a pond with visible water and a fishing rod."}
topic_plan: "self"
fast_check: "tests of the changed module"
deep_check: "landing gate and pictures after the bake"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
stage: "handed-over"
branch: "mapedit/last-1229@7a0509cf912cc562863f07b941f39402458318de"
worktree: "mume3d-last-mapedits-1229"
stage_note: "handed over for the next bake"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "Ten map edits 1227", "machine": "archalpha", "worktree": "mume3d-last-mapedits-1229", "branch": "mapedit/last-1229@7a0509cf912cc562863f07b941f39402458318de", "started": "2026-12-29T14:21:33Z"}
---

# MAPEDIT.1612 — Seriously, where is the pond? Where is fishing?

## Request and captured context

```json
{
  "context": {
    "current_room": "117627",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117627"
  },
  "created_at": "2026-12-28T23:57:41Z",
  "description": "Seriously, where is the pond? Where is fishing?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 158502,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 5.1,
      "looking_down_degrees": 3.9,
      "position": [
        3408,
        0.55,
        1251
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "1816362f94370459f25b36b14bd6316e",
  "rooms": [
    {
      "authored": {
        "centre": [
          239,
          -113
        ],
        "frame": "space:bree",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          239,
          -113,
          -0.217391297221184
        ]
      },
      "key": "mume:14551021",
      "map_id": "117627",
      "mmapper_cell": [
        239,
        -113,
        0
      ],
      "name": "Pier upon a Small Pond"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-28T23:57:47.444Z"
  }
}
```

## What the picture shows

**View:** The camera stands at about x 3408, y 0.55, z 1251, looking north (heading 5.1°, a slight turn east) and tilted down about 4°. Its height is roughly one metre, so it is at ground or dock level. The viewed and current room is Pier upon a Small Pond (map id 117627).

**What is drawn:**
- **Ground, near:** a large floor of brown wooden planks fills the lower foreground. It reads as the dock.
- **Ground, far:** grass patches with a grey-green lawn and a darker dirt path running toward the back.
- **Ceiling:** a wooden beamed roof spans the top of the picture.
- **Left:** a half-timbered wall with a dark wooden post and beam structure.
- **Right:** a tall grey stone wall, with a timber-framed corner at the far right.
- **Back:** a row of buildings with green-painted panels, windows, a wooden door, and a dark figure or statue near the centre.
- **Props:** a wooden table with two stools and a chair at the right; a chair and two log stumps or barrels on the left and right edges.
- **Labels:** none in the 3D view. The room text and minimap appear only as UI overlays.

**What looks wrong against the request:** The request asks where the pond and fishing are. The viewed room is described as a dock over water with fishing tools, but no water surface, pier pilings, boat, or fishing rod appears in the picture. The planked floor sits directly on grass and a dirt path, so the pond is missing from the drawn scene. The fishing trade tools mentioned in the description are also not visible.

**Also seen:** The water body is absent under and around the dock, so the dock appears to float on land. The stone wall and timber walls look like street-level buildings rather than a shack facing west with thick walls.

**Likely pieces:** The request most likely points at Pier upon a Small Pond (117627), specifically its missing water and dock geometry. I am fairly confident (about 80%) because the room name, description, and viewed room all match the complaint. The exact cause, whether a missing water tile or a dock without a pond terrain, is a guess.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- 117627 shows a dock over a pond with visible water and a fishing rod.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1612.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
