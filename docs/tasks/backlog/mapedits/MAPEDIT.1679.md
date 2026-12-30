---
id: "MAPEDIT.1679"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "152a605b3ccc8860bd6fdadaca5223bd"
requested_at: "2026-12-29T00:01:56Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "The reported room is drawn as a cave, with no built wall kit"}
topic_plan: "self"
fast_check: "masonry_rule_smoke"
deep_check: "picture of the reported view on the new bake"
landed: "f1b9edd9ca61 2026-12-30"
landed_work: "3fb26f34a68f"
visual_proof: {"landed": "f1b9edd9ca61 2026-12-30", "scope": "6afcb9ea2d9515c25a351310eed9c2feb28a9ce1c34f523b6018f9a3b42641c2", "cameras": ["5102|3851.42:14.92:977.23:349.3:15.2"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1679/e3d2cac91daff8502c9e3ec5065f358e9f090f289515447f915b592f15c8a042-2026-12-30-5102-player.png", "<keep>/finds/after-pictures/MAPEDIT.1679/6b83ebcb99d7aa3cbbd144ed00804d83b2742e14804118a699a3d46abc1fe8b3-2026-12-30-5102-overview.png"], "condition": "The reported room is drawn as a cave, with no built wall kit", "head": "595e56391ad38c7927d240093df0c8828e7e6869", "reason": "5102-player: rock floor and rock walls all round, the brown wall pieces are gone. The masonry at the south opening is the crawlway 5103, whose text names stone cladding."}
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "3fb26f34a68f", "verdict": "land", "check": ["masonry_rule_smoke"], "source": "storage/tmp/hardening/review-map2.md", "landed": "f1b9edd9ca61 2026-12-30", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
closed: "2026-12-30"
---

# MAPEDIT.1679 — and this should be a cave. But it uses the old cave wall kit, which should be retired

## Request and captured context

```json
{
  "context": {
    "current_room": "5102",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5102"
  },
  "created_at": "2026-12-29T00:01:56Z",
  "description": "and this should be a cave. But it uses the old cave wall kit, which should be retired",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 123248,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 349.3,
      "looking_down_degrees": 15.2,
      "position": [
        3851.42,
        14.92,
        977.23
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "152a605b3ccc8860bd6fdadaca5223bd",
  "rooms": [
    {
      "authored": {
        "centre": [
          266,
          -94
        ],
        "frame": "space:a-great-dirty-cave",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:weathertop-2",
        "position": [
          266,
          -93,
          0
        ]
      },
      "key": "mume:16553788",
      "map_id": "5102",
      "mmapper_cell": [
        266,
        -94,
        0
      ],
      "name": "A Great, Dirty Cave"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:02:02.967Z"
  }
}
```

## What the picture shows

**View:** The camera stands low in the cave, looking north with a heading of about 349° (slightly west of north), tilted down about 15°. The viewed room is 5102, "A Great, Dirty Cave", which is also the current room. The client is offline, so the 3D view is the only live output.

**What is drawn:**
- **Floor:** Brown packed earth or dirt, with a rough, uneven surface toward the middle and the far side of the room.
- **Far (north) wall:** Brown rock with rounded, pillar-like stalagmite shapes standing along it, plus a dark recess at the top.
- **Left (west) side:** A pale grey stone block wall and a low battlement-style wall with crenellations sitting on the ground, with lit gaps near its base.
- **Right (east) side:** A similar grey crenellated wall section running along the right edge, with a grey slab-like block at the far right.
- **Near (south) side:** The room opens toward the viewer; a grey crenellated wall segment sits in the lower middle.
- **Figure:** A small figure stands in the middle of the floor, with a glowing orange-yellow base.
- **Labels:** A yellow "E" floats on the right wall, a yellow "S" floats near the lower left, and "↑ A Break in the Great Hedge" sits to the right with an upward arrow. This last label is most likely a neighbouring room.

**What looks wrong against the request:** The request says this should be a cave, but the walls are the old grey stone/crenellated cave wall kit, the one to be retired. This applies to the left wall, the right wall, and the low segment near the viewer. The rough brown rock at the back is the cave look the request wants.

**Also seen:**
- The "E" label sits on the east side, but the room's exits are listed as south, up and down only, with no east exit. This may be a stray marker.
- The grey slab at the far left edge looks like a floating or misplaced wall piece (a guess).
- The "S" arrow is consistent with the south exit.

**Likely target:** Room 5102 (map id 5102, "A Great, Dirty Cave"). I am highly confident of this, since it is the only captured room and the current and viewed room. The wall kit pieces are on this room. Lower confidence applies to the "A Break in the Great Hedge" neighbour, which is not captured.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The reported room is drawn as a cave, with no built wall kit

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1679.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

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
- <keep>/finds/after-pictures/MAPEDIT.1679/e3d2cac91daff8502c9e3ec5065f358e9f090f289515447f915b592f15c8a042-2026-12-30-5102-player.png
- <keep>/finds/after-pictures/MAPEDIT.1679/6b83ebcb99d7aa3cbbd144ed00804d83b2742e14804118a699a3d46abc1fe8b3-2026-12-30-5102-overview.png

## Independent review 2026-12-29 · 3fb26f34a68f · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 3fb26f34a68f
- verdict: land
- check: masonry_rule_smoke
- source: storage/tmp/hardening/review-map2.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40
