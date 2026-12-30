---
id: "MAPEDIT.1681"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3e03bd65c926c97e0349224bf5b4aa9c"
requested_at: "2026-12-29T00:04:20Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "The reported room is drawn as a cave, with no built wall kit"}
topic_plan: "self"
fast_check: "masonry_rule_smoke"
deep_check: "picture of the reported view on the new bake"
landed: "f1b9edd9ca61 2026-12-30"
landed_work: "3fb26f34a68f"
visual_proof: {"landed": "f1b9edd9ca61 2026-12-30", "scope": "a552c1a89aefcac93ce5515e7e0598a84b53eef30ad2622cfe332a8d72b92fa7", "cameras": ["5117|3679.43:33.98:941.88:0.8:37.8"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1681/2f9c4a6b3ac90fbda2b5a61e4de3c162d2c50bdad95ebe848f7ed571238c2ee6-2026-12-30-5117-player.png", "<keep>/finds/after-pictures/MAPEDIT.1681/d5ea3b214e498e0dde4b0b9b35312a9bc47d115b69e89237cc36d1d5d5199377-2026-12-30-5117-overview.png"], "condition": "The reported room is drawn as a cave, with no built wall kit", "head": "595e56391ad38c7927d240093df0c8828e7e6869", "reason": "5117-player: the passage is a rock tunnel from the south to the winding stair, no masonry."}
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "3fb26f34a68f", "verdict": "land", "check": ["masonry_rule_smoke"], "source": "storage/tmp/hardening/review-map2.md", "landed": "f1b9edd9ca61 2026-12-30", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
closed: "2026-12-30"
---

# MAPEDIT.1681 — also cave, roughly hewn says the description

## Request and captured context

```json
{
  "context": {
    "current_room": "5117",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5117"
  },
  "created_at": "2026-12-29T00:04:20Z",
  "description": "also cave, roughly hewn says the description",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 144886,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0.8,
      "looking_down_degrees": 37.8,
      "position": [
        3679.43,
        33.98,
        941.88
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "3e03bd65c926c97e0349224bf5b4aa9c",
  "rooms": [
    {
      "authored": {
        "centre": [
          256,
          -91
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
          256,
          -91,
          0
        ]
      },
      "key": "mume:12162645",
      "map_id": "5117",
      "mmapper_cell": [
        256,
        -92,
        0
      ],
      "name": "The Long Passageway"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:04:26.866Z"
  }
}
```

## What the picture shows

**View:** The camera stands high and behind the player, looking north (heading 0.8°) and tilted down about 38°. The viewed room is The Long Passageway (map id 5117), the player's current room. The player's avatar stands near the centre of the room, with a cyan ring on the ground beneath it.

**What is drawn:**
- **Floor:** grey-brown paved cobblestones covering the whole room.
- **North (far):** a tall pale stone block wall with a flat top. Its top edge is a horizontal band.
- **West (left) and East (right):** tall light-tan masonry walls running toward the camera. The east side gives way to dark grey rock and a cliff face beyond it.
- **Near the north-east:** a stone well or fountain-like structure with a low round basin and a central pillar. A small upward arrow floats beside it.
- **Props:** several dark brown, lumpy rock shapes scattered across the floor, possibly the stalagmites from the description.
- **Background:** dark, shadowy cave or rock surfaces fill the top and right of the frame.
- **Far right:** a dark wooden-looking frame or gate standing on the rock ledge.
- **Minimap (top right):** shows the local room layout. The "Trout Inn" label is visible on the left edge.

**What looks wrong against the request:** The request asks for a cave, roughly hewn, as the description says. The room's walls are built, dressed masonry blocks, and the floor is laid cobblestone. Those read as a town courtyard, not an unworked limestone tunnel. The walls should be rough rock, and the floor should be irregular rock or stone, not paving.

**Also seen:**
- The upward arrow beside the well stands in for the "up" exit, floating in the room rather than attached to a wall or opening.
- The wooden frame on the far right has no clear connection to the room.
- The cave background does not clearly bound the room, so the edges of the rooms look unfinished.

**Likely target:** The Long Passageway (5117). I am fairly sure, since it is the only captured room and the description matches the request's cave wording. The masonry walls and paved floor are the likely pieces to change, though I am not certain which surfaces the request covers. The up arrow beside the well is a probable exit marker.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The reported room is drawn as a cave, with no built wall kit

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1681.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-29 · 3fb26f34a68f · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 3fb26f34a68f
- verdict: land
- check: masonry_rule_smoke
- remaining: pictures after the next bake
- source: storage/tmp/hardening/review-map2.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Verification 2026-12-30: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1681/2f9c4a6b3ac90fbda2b5a61e4de3c162d2c50bdad95ebe848f7ed571238c2ee6-2026-12-30-5117-player.png
- <keep>/finds/after-pictures/MAPEDIT.1681/d5ea3b214e498e0dde4b0b9b35312a9bc47d115b69e89237cc36d1d5d5199377-2026-12-30-5117-overview.png

## Independent review 2026-12-29 · 3fb26f34a68f · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 3fb26f34a68f
- verdict: land
- check: masonry_rule_smoke
- source: storage/tmp/hardening/review-map2.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40
