---
id: "MAPEDIT.1750"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f294e35ac270d9e232f07d3fe8fdf28d"
requested_at: "2026-12-29T15:54:17Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "A creature that dies is at once named as a corpse and loses its target rings"}
topic_plan: "self"
fast_check: "combat_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "ae2e1a42ade2 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["combat_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "ae2e1a42ade2 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1750 — after targets died, they ar estill marked red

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
  "created_at": "2026-12-29T15:54:17Z",
  "description": "after targets died, they ar estill marked red",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 146950,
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
  "request_id": "f294e35ac270d9e232f07d3fe8fdf28d",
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
    "received_at": "2026-12-29T15:54:23.931Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading 0, north up on the picture), tilted about 46° down, at height 32.4 from above the Road to the Grey Havens (map id 1864). This is the viewed and current room. The camera sits almost over the room's centre, so the view is of open ground rather than a room with walls.

**What is drawn:**
- **Ground:** Tan-brown dirt covering the whole frame. A darker, trampled band of road runs east-west across the middle, roughly from the centre-left to the right edge.
- **Walls, doors, stairs, water, cliffs, buildings:** None are visible.
- **Props:** Scattered dark brown stones and boulders, mostly in the upper half and at the left and right edges. A few are near the top-left and top-right.
- **Figures and labels (floating UI, not map geometry):**
  - Grey wolf, centre (about 965, 600), with a red ring around it.
  - Great rat, just right of the wolf, with a red ring.
  - Boar cub, lower right of the wolf (about 1075, 680), with a red ring.
  - A player figure (Agronom) just below the wolf, with a cyan ring.
  - Young ranger, right of centre (about 1445, 640), with a grey ring and no red marker.
- **Chat log:** Shows the player bashing the grey wolf and boar cub, and the bug-report text entered in the box.
- **Minimap, top right:** Not part of the viewed room's 3D scene.

**What looks wrong against the request:** The request says that after the targets died, they are still marked red. In the picture, the red rings remain on the grey wolf, great rat and boar cub, which are the targets. They should clear once the targets are dead. The picture itself cannot confirm the deaths, since the creatures are still drawn standing, but the request says they died.

**Also seen:** Nothing else looks broken. The ground has no gaps, floating pieces or overlapping walls.

**Likely pieces:** The request points at the target-marker overlay for room 1864 (The Road to the Grey Havens), not at the room geometry. The overlay file named in the context, data/world_overlay.json, is the most likely place to check. My confidence is moderate: the red rings are plainly the marked targets, but I cannot see the death state from the picture alone.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- A creature that dies is at once named as a corpse and loses its target rings.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1750.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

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
