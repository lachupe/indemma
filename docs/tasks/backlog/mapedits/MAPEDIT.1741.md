---
id: "MAPEDIT.1741"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Hardening"
request_id: "861e4320b24607d9e3f9e6119139c3a5"
requested_at: "2026-12-29T01:14:31Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "The east exit of room 17857 is an opening, not a wall"}
topic_plan: "self"
fast_check: "test_city_crowns.py"
deep_check: "picture of the reported view on the new bake"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "e398ef2c61b6", "verdict": "land", "check": ["test_city_crowns.py"], "remaining": "pictures after the next bake", "source": "storage/tmp/hardening/review-fornost.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "hardening-swarm"]
stage: "handed-over"
branch: "fix/reports-fornost-1229@e398ef2c61b6f88078e03919436f867cc0f4acb7"
worktree: "mume3d-hs-fornost"
assignment: {"session": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "name": "Hardening", "machine": "archalpha", "worktree": "mume3d-hs-fornost", "branch": "fix/reports-fornost-1229@e398ef2c61b6f88078e03919436f867cc0f4acb7", "started": "2026-12-29T20:03:00Z"}
---

# MAPEDIT.1741 — no exit east as well, a wall

## Request and captured context

```json
{
  "context": {
    "current_room": "17857",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17857"
  },
  "created_at": "2026-12-29T01:14:31Z",
  "description": "no exit east as well, a wall",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 194504,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 59.9,
      "looking_down_degrees": 23.5,
      "position": [
        3049.02,
        10.31,
        -346.22
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "861e4320b24607d9e3f9e6119139c3a5",
  "rooms": [
    {
      "authored": {
        "centre": [
          217,
          -13
        ],
        "frame": "space:fornost-erain",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          217,
          -13,
          1
        ]
      },
      "key": "mume:4294321",
      "map_id": "17857",
      "mmapper_cell": [
        219,
        -15,
        0
      ],
      "name": "Above the Gate of Fornost"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T10:26:09.242Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands in the room and looks northeast, roughly 60° from north (between north and east, closer to east). It is set about 23° below horizontal, at ground-level height. The viewed room is 17857, "Above the Gate of Fornost". The player stands near the centre of the view, inside a cyan ring.

**2. What is drawn:**
- **Floor:** pale tan and grey rectangular flagstones. Near the bottom right is a dark iron grate, a square of crossed bars, which may be the floor holes the description mentions.
- **Far wall (ahead, right of centre):** a tall stone wall with a large round-arched opening. Through the arch is a dark interior. This is the most prominent feature.
- **Left wall:** a stone-block wall running away from the camera, with no visible opening in the frame.
- **Right wall:** stone blocks running toward the camera, with a raised stone ledge or upper course along the top edge.
- **Top of frame:** a higher stone platform or ledge, with a few small bright glints on its surface.
- **Figure:** a robed, bearded man (the player's character) standing on the floor.
- **Labels:** none in the 3D view. The top-right minimap shows room 17857 marked by a white dot.

**3. What looks wrong against the request:**
- The request says there should be no east exit and a wall instead. The round-arched opening on the far wall, ahead and to the right of the view, appears to be that east exit, drawn as an open archway. It should be a solid wall with the same stone blocks.
- The room text lists "Exits: east, [west]" with a door to the west. The archway is the only opening I can see, so the west door is not in the frame.

**Also seen:** The picture shows no grey slabs, floating pieces or overlapping walls. The bright glints are likely lighting effects.

**4. Likely target:** Room 17857, "Above the Gate of Fornost" (mmapper cell 219, -15, 0). The request most likely points at the arched east opening on its far wall. I am fairly confident (about 75%) that the arch is the east exit. I cannot confirm from the picture alone that it is the east exit rather than another opening.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The east exit of room 17857 is an opening, not a wall

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1741.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-29 · e398ef2c61b6 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: e398ef2c61b6
- verdict: land
- check: test_city_crowns.py
- remaining: pictures after the next bake
- source: storage/tmp/hardening/review-fornost.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40
