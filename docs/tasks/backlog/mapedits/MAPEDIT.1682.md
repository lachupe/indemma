---
id: "MAPEDIT.1682"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "de114b3ef2931347dda8abc9d5b33b41"
requested_at: "2026-12-29T00:05:30Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "The reported room is drawn as a cave, with no built wall kit"}
topic_plan: "self"
fast_check: "masonry_rule_smoke"
deep_check: "picture of the reported view on the new bake"
landed: "b19e037f35f1 2026-12-30"
landed_work: "3fb26f34a68f"
visual_proof: {"landed": "b19e037f35f1 2026-12-30", "scope": "acf271ae46bec2a351bad6206d44ae9eb3abf9f0a4fab29e6507824f58a71f70", "cameras": ["116351|3704.65:20.87:871.9:10.3:32.7"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1682/a0ce1445056a866418991ad6f3ecf8ac106b59301b2d2174d1ceedc88637bc5c-2026-12-30-116351-player.png", "<keep>/finds/after-pictures/MAPEDIT.1682/95826f02d3d061e5095e881d0fd7c7bcea9af9837d5b6f56a050fd34d1ae17a4-2026-12-30-116351-overview.png"], "condition": "The reported room is drawn as a cave, with no built wall kit", "head": "595e56391ad38c7927d240093df0c8828e7e6869", "reason": "116351-player: the end of the ledge is rock joined to the ledge to the west, the brown wall pieces are gone."}
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "3fb26f34a68f", "verdict": "land", "check": ["masonry_rule_smoke"], "source": "storage/tmp/hardening/review-map2.md", "landed": "b19e037f35f1 2026-12-30", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
closed: "2026-12-30"
---

# MAPEDIT.1682 — why is this part suddenly old cave kit??

## Request and captured context

```json
{
  "context": {
    "current_room": "116351",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "116351"
  },
  "created_at": "2026-12-29T00:05:30Z",
  "description": "why is this part suddenly old cave kit??",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 171494,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 10.3,
      "looking_down_degrees": 32.7,
      "position": [
        3704.65,
        20.87,
        871.9
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "de114b3ef2931347dda8abc9d5b33b41",
  "rooms": [
    {
      "authored": {
        "centre": [
          258,
          -88
        ],
        "frame": "space:weathertop-2",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:weathertop-2",
        "position": [
          258,
          -88,
          1
        ]
      },
      "key": "mume:3162265",
      "map_id": "116351",
      "mmapper_cell": [
        258,
        -88,
        0
      ],
      "name": "End of the Ledge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:05:36.812Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands above and behind the room, heading about 10° (almost north, slightly east), looking down about 33°. The viewed room is End of the Ledge (map id 116351), the player's current room. The view looks south-east down into the room below it.

**2. What is drawn:**
- **Floor, lower centre:** grey cobbled or flagstone ground with irregular cracks. A tan slab with a down arrow sits near the centre and carries the label "The Bottom of Theddin's Deep, 1 storey down".
- **Figure:** a small player character stands on the floor, left of centre, with a cyan selection ring at its feet.
- **Back wall, north/far:** a tan wall with rounded pillars or columns, some partly embedded in the wall.
- **Left, west:** rough brown natural rock faces, rising high, in the style of the cave kit.
- **Right, east:** grey ashlar-style block walls, with a strip of paler stone along the top.
- **Overlay labels:** a tooltip reads "down: The Bottom of Theddin's Deep, 1 storey down". Blue arrows in the top-left are interface markers, not map pieces.

**3. What looks wrong against the request:** The request asks why this part is suddenly old cave kit. The rough brown rock on the left and the rock-textured walls around the ledge look like the old cave style. The room text describes smooth, wet-free limestone of the Deep's ledge, which does not match the rough, earthy rock shown. The grey ashlar walls on the right also do not match the cave description.

**Also seen:** the floor shows a clear seam where the cobbles meet the wall, and the pillars look like separate pieces stuck to the back wall.

**4. Likely target:** The request most likely points at the End of the Ledge (116351) rock surfaces, especially the rough cave rock on its west and the walls facing the Deep. I am moderately sure (about 60%) about the ledge walls. I am less sure whether the pillars and the grey ashlar walls are part of the complaint, since the request may refer to the whole Deep area below, which is "The Bottom of Theddin's Deep" (not identified by map id in the context).

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The reported room is drawn as a cave, with no built wall kit

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1682.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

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
- <keep>/finds/after-pictures/MAPEDIT.1682/a0ce1445056a866418991ad6f3ecf8ac106b59301b2d2174d1ceedc88637bc5c-2026-12-30-116351-player.png
- <keep>/finds/after-pictures/MAPEDIT.1682/95826f02d3d061e5095e881d0fd7c7bcea9af9837d5b6f56a050fd34d1ae17a4-2026-12-30-116351-overview.png

## Independent review 2026-12-29 · 3fb26f34a68f · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 3fb26f34a68f
- verdict: land
- check: masonry_rule_smoke
- source: storage/tmp/hardening/review-map2.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40
