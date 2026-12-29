---
id: "MAPEDIT.1749"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "bdb257081164cac4480b68ea1e014062"
requested_at: "2026-12-29T15:54:06Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "A bashed animal now falls on its side, and your own bash is announced in large letters"}
topic_plan: "self"
fast_check: "combat_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "ebc6c48a1c9e 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["combat_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "ebc6c48a1c9e 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1749 — bash did not show any animation or success message otherwise then in log

## Request and captured context

```json
{
  "context": {
    "current_room": "1864",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1864"
  },
  "created_at": "2026-12-29T15:54:06Z",
  "description": "bash did not show any animation or success message otherwise then in log",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 147626,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        1501,
        32.41,
        884.07
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "bdb257081164cac4480b68ea1e014062",
  "rooms": [
    {
      "authored": {
        "centre": [
          120,
          -89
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
          120,
          -89,
          2.3462975025177
        ]
      },
      "key": "mume:16549219",
      "map_id": "1864",
      "mmapper_cell": [
        120,
        -89,
        0
      ],
      "name": "The Road to the Grey Havens"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T15:54:12.464Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks north (heading 0) from high above, tilted down about 46 degrees, with a 40-degree field of view. The player, Agronom, stands in the viewed room, The Road to the Grey Havens (map id 1864), which is also the current room. The camera is not at a fixed compass point. The view is centred on the room's open ground.

**2. What is drawn:**
- **Ground:** Olive-brown dirt and grass covering the whole view, with scattered grey and brown rocks and small grass tufts.
- **Road:** A darker, worn strip runs roughly east-west across the middle of the view, a little south of centre.
- **Player:** Agronom stands on the road near the lower centre, with a cyan ring under the figure.
- **Mobs:** Three creatures sit north-east of the player, each with a red target ring and a name label: Grey wolf (upper left of the group), Great rat (between wolf and cub, partly overlapped), and Boar cub (to the right, lower).
- **Walls, doors, stairs, water, cliffs, buildings:** None are drawn. No exits or room boundaries are visible in the 3D view.
- **UI:** Chat log at the lower left, shows "Your bash at a grey wolf sends it sprawling" and "Your bash at a boar cub sends it sprawling". A bug report box is open at the bottom centre. A minimap is at the top right.

**3. What looks wrong against the request:** The request says bash gives no animation or success message in the view, only in the log. The picture agrees: the wolf and cub are marked with red rings and the log shows the bash results, but the 3D view shows no bash animation, knock-back, or floating feedback on the targets. The wolf and cub appear in the same positions with no visible change.
- **Also seen:** The bug report box is partly filled with "...imation or success message otherwise then in log", which is UI text, not map content. No gaps, floating or sunken pieces, or overlapping walls are visible in the map.

**4. Likely target:** The request most likely points at the combat feedback on the mobs around the player in room 1864, The Road to the Grey Havens. Confidence: high for the room, medium for the exact issue, since the request is about combat display rather than map geometry.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- A bashed animal now falls on its side, and your own bash is announced in large letters.
- A bashed animal now really lies down instead of lowering its head.
- A stunned animal keeps its lowered head while a bashed one falls over.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1749.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`combat_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: combat_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: combat_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
