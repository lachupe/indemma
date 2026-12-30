---
id: "MAPEDIT.1739"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7d86ce57a8d328431778cfbe0f5fdb23"
requested_at: "2026-12-29T01:14:06Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "The gate below room 17857 stays visible from above"}
topic_plan: "self"
fast_check: "gate_from_above_smoke"
deep_check: "picture of the reported view on the new bake"
landed: "e398ef2c61b6 2026-12-30"
landed_work: "e398ef2c61b6"
visual_proof: {"landed": "e398ef2c61b6 2026-12-30", "scope": "92c0aea7e6c44d78b7f137ff30882ea6434b7a470c1601b39ff4b33ed3786646", "cameras": ["17857|3060.14:44.53:-314.19:349.3:45.6"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1739/f96b26929a219e2c795941e7d31a028554b0570cc1f84aea810331dc1e1de6d3-2026-12-30-17857-player.png", "<keep>/finds/after-pictures/MAPEDIT.1739/23ac481669a41f96a9068e4b67ca972237f8eb43677529c9366e92022d02ec40-2026-12-30-17857-down.png", "<keep>/finds/after-pictures/MAPEDIT.1739/29fcaef8bdce0bb7bd76b31be71995e3c31125d18fc576da8ffb1b5627272a8e-2026-12-30-17857-overview.png"], "condition": "The gate below room 17857 stays visible from above", "head": "595e56391ad38c7927d240093df0c8828e7e6869", "reason": "17857-player: the barred gate stands in the opening of the wall below the room, where the request picture shows it empty."}
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "hardening-swarm"]
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "e398ef2c61b6", "verdict": "land", "check": ["gate_from_above_smoke"], "source": "storage/tmp/hardening/review-fornost.md", "landed": "e398ef2c61b6 2026-12-30", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
closed: "2026-12-30"
---

# MAPEDIT.1739 — there the gate below is not seen anymore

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
  "created_at": "2026-12-29T01:14:06Z",
  "description": "there the gate below is not seen anymore",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 189344,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 349.3,
      "looking_down_degrees": 45.6,
      "position": [
        3060.14,
        44.53,
        -314.19
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "7d86ce57a8d328431778cfbe0f5fdb23",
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
    "received_at": "2026-12-29T01:14:12.331Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks roughly north (heading 349°, slightly west of north) from high above, tilted about 46° down, with a 40° field of view. It is aimed at the viewed room, "Above the Gate of Fornost" (map id 17857), which is also the player's current room. The player figure stands on the wooden floor near the bottom centre of the view.

**2. What is drawn:**
- **Centre, floor level:** a raised rectangular platform of brown wooden planks, bounded by pale stone-brick walls on the north (far) and west (left) sides.
- **Centre-right:** a wooden table holding a large round dark pot, with a small seated or standing figure nearby.
- **Lower centre, on the planks:** a dark iron grate or grid (about x 1000–1070, y 770–790). This is probably one of the floor holes the room description mentions.
- **South (near), lower centre:** a dark doorway or opening in the stone wall under the grate.
- **Left and far left:** a large flat grey-brown paved yard at lower level, with a small square dark hole in its surface (about x 745, y 485).
- **Right, lower-right corner:** a large round dark opening or cylinder in stone, unclear in scale.
- **Top and far areas:** stone buildings and roofs, with a red-tiled roof at upper right.
- **Overlay:** a "bug report" text box sits over the lower-middle of the picture. It is not part of the map.

**3. What looks wrong against the request:** The request says the gate below is no longer seen. In the picture, the passage and portcullis below the floor holes are not drawn. The grate on the planks is visible, but the space beneath it is dark and empty, with no gate or portcullis shape. This is the most likely break. Also seen: the grey paved yard and the round opening at lower right look like separate pieces, and their connection to the room is unclear.

**4. Likely target:** The request most likely points at the portcullis/passage below the floor grate in room 17857, "Above the Gate of Fornost". Confidence is moderate, about 65%. The room is the only captured room, so nothing else is in play.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The gate below room 17857 stays visible from above

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1739.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-29 · e398ef2c61b6 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: e398ef2c61b6
- verdict: land
- check: gate_from_above_smoke
- remaining: pictures after the next bake
- source: storage/tmp/hardening/review-fornost.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Verification 2026-12-30: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1739/f96b26929a219e2c795941e7d31a028554b0570cc1f84aea810331dc1e1de6d3-2026-12-30-17857-player.png
- <keep>/finds/after-pictures/MAPEDIT.1739/23ac481669a41f96a9068e4b67ca972237f8eb43677529c9366e92022d02ec40-2026-12-30-17857-down.png
- <keep>/finds/after-pictures/MAPEDIT.1739/29fcaef8bdce0bb7bd76b31be71995e3c31125d18fc576da8ffb1b5627272a8e-2026-12-30-17857-overview.png

## Independent review 2026-12-29 · e398ef2c61b6 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: e398ef2c61b6
- verdict: land
- check: gate_from_above_smoke
- source: storage/tmp/hardening/review-fornost.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40
