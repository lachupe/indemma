---
id: "MAPEDIT.1746"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "336bfdcf855558000d934f98a4e45dba"
requested_at: "2026-12-29T15:48:56Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "The reported place is an instance of its own, entered from the world"}
topic_plan: "self"
fast_check: "test_trunk_hollow.py"
deep_check: "picture of the reported view on the new bake"
landed: "a57f12f06472 2026-12-30"
landed_work: "3fb26f34a68f"
visual_proof: {"landed": "a57f12f06472 2026-12-30", "scope": "14ab7af7992c235c5c07d0d9dca73af12840023def0d4a7fac5ae079a8b5c091", "cameras": ["2201|1888.85:20.64:818.87:0:45.8"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1746/2e07ae8fea1dad58ad061a270a3ffb9600ef43b3eeb4d9005eebb29f4d521094-2026-12-30-2201-player.png", "<keep>/finds/after-pictures/MAPEDIT.1746/d482b3dba24a492d76b60d7190827475c74ffd2a09d80221cee597e6ca78630c-2026-12-30-2201-overview.png"], "condition": "The reported place is an instance of its own, entered from the world", "head": "595e56391ad38c7927d240093df0c8828e7e6869", "reason": "2201-player: Below the Tree is drawn alone as an earthen hollow with its way up to At the Base of a Large Tree, without the land around it."}
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "3fb26f34a68f", "verdict": "land", "check": ["test_trunk_hollow.py"], "source": "storage/tmp/hardening/review-map2.md", "landed": "a57f12f06472 2026-12-30", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
closed: "2026-12-30"
---

# MAPEDIT.1746 — make this place an instance I guess

## Request and captured context

```json
{
  "context": {
    "current_room": "2201",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "2201"
  },
  "created_at": "2026-12-29T15:48:56Z",
  "description": "make this place an instance I guess",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 145352,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        1888.85,
        20.64,
        818.87
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "336bfdcf855558000d934f98a4e45dba",
  "rooms": [
    {
      "authored": {
        "centre": [
          144,
          -85
        ],
        "frame": "space:at-the-base-of-a-large-tree",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "",
        "position": [
          144,
          -85,
          -0.164391309022903
        ]
      },
      "key": "mume:8322764",
      "map_id": "2201",
      "mmapper_cell": [
        143,
        -85,
        0
      ],
      "name": "Below the Tree"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T15:49:01.082Z"
  }
}
```

## What the picture shows

**1. View**
The camera looks north (heading 0, north up on the map) and tilts down about 46 degrees from a high position, over the viewed room 2201 "Below the Tree", which is also the current room. The player stands near the centre of the tile.

**2. What is drawn**
- **Ground:** a flat, grey-olive clearing fills the centre of the tile. Its edges are hard-cut.
- **North:** a dark blue-grey flat plane sits behind the trees near the top edge. Beyond it, a wooden rail fence with posts runs across the top of the view, outside the tile.
- **East:** a blue-grey strip is visible near the right edge.
- **Around the clearing (all sides):** dense rounded trees and bushes in olive and dark green, some overlapping the ground.
- **Centre-left:** a reddish-brown upright post or trunk stands among the trees, with a dark-green bush in front of it.
- **Centre:** the player figure stands on the ground inside a cyan selection ring.
- **Centre-right, floating:** a small pale up-arrow hovers above the ground, marking an up exit.
- **UI overlay:** the room name "Below the Tree" and the id #2201 are drawn in the interface, not in the 3D scene.

**3. What looks wrong against the request**
The request asks to make this place an instance. It does not ask for a visual fix, so no visible change is named by the request itself. Possibly relevant: the room is an open clearing bounded by trees, and nothing in the picture marks it as separate or unique.

Also seen:
- The up-arrow floats in mid-air, standing for the up exit.
- The blue-grey planes at the north and east edges look like flat water or sky placed over the trees, not sitting on the ground.
- The reddish post in the middle-left is unclear: it could be a trunk or a stump.

**4. Likely target**
The request most likely points at room 2201 "Below the Tree" (map id 2201, key mume:8322764), which is the viewed and current room. Confidence is moderate, since the request is vague and no room-specific error is shown.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The reported place is an instance of its own, entered from the world

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1746.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-29 · 3fb26f34a68f · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 3fb26f34a68f
- verdict: land
- check: test_trunk_hollow.py
- remaining: pictures after the next bake
- source: storage/tmp/hardening/review-map2.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Verification 2026-12-30: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1746/2e07ae8fea1dad58ad061a270a3ffb9600ef43b3eeb4d9005eebb29f4d521094-2026-12-30-2201-player.png
- <keep>/finds/after-pictures/MAPEDIT.1746/d482b3dba24a492d76b60d7190827475c74ffd2a09d80221cee597e6ca78630c-2026-12-30-2201-overview.png

## Independent review 2026-12-29 · 3fb26f34a68f · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 3fb26f34a68f
- verdict: land
- check: test_trunk_hollow.py
- source: storage/tmp/hardening/review-map2.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40
