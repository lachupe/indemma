---
id: "MAPEDIT.1748"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "cea63cdfbfc449aa52efcfa2b88386ff"
requested_at: "2026-12-29T15:53:15Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "A bashed animal now falls on its side, and your own bash is announced in large letters"}
topic_plan: "self"
fast_check: "combat_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "fb740bd1760b 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["combat_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "fb740bd1760b 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1748 — bash didnt work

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
  "created_at": "2026-12-29T15:53:15Z",
  "description": "bash didnt work",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 199252,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        1501.06,
        18.29,
        869.29
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "cea63cdfbfc449aa52efcfa2b88386ff",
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
    "received_at": "2026-12-29T15:53:21.277Z"
  }
}
```

## What the picture shows

**View:** Third-person camera at about 18 units high, heading north (0°), tilted about 46° down, so it looks over the player's shoulder toward the north. The player, Agronom, stands in the viewed room, The Road to the Grey Havens (map id 1864), which is also the current room.

**What is drawn:**
- **Ground:** Olive-green grass with scattered grass tufts covers the upper (northern, far) half of the view. The lower (southern, near) half is grey stony or cobbled ground. The transition runs across the middle of the screen.
- **Walls, doors, stairs, water, cliffs, buildings:** None visible. No openings or exit arrows appear in the 3D view.
- **Props:** Two small bushes on the grass to the north-west (upper left), and some tufts.
- **Figures:**
  - A grey wolf at centre, with a red target ring and a blue dashed ring, labelled "Grey wolf / Wounded / Miss".
  - A great rat to the right (east), with a red ring, labelled "Great rat".
  - Agronom at the bottom centre, with a shield and a hammer, standing on a cyan ring.
- **HUD:** Chat log shows "Your bash at a grey wolf sends it sprawling", "Good job!", then "Bash someone already bashed? Aren't we funny? ×2". A bug-report box reads "bash didnt work". The minimap (top right) shows the wider road network with a "Greenholm" label.

**What looks wrong against the request:**
- The request says bash did not work. The chat shows the first bash did work (the wolf was sent sprawling, and "Good job!" appeared). The failure is only the repeated bashes, which the game refused as "already bashed". This is a combat-command issue, not a map issue.
- The wolf's health bar is mostly drained and it is marked Wounded, so the attack's effect is visible.

**Also seen:**
- The camera's position (1501, 869) does not match the room's display position (120, -89). The scene shown is clearly the player's surroundings, so the mismatch is probably just the capture's frame and does not affect the report.
- Nothing else looks broken: no floating or sunken pieces, grey slabs, or overlapping walls.

**Likely target:** The request most likely concerns the combat action in room 1864 (The Road to the Grey Havens). This is a fairly confident guess (about 70%), since the map shows nothing about the room's geometry that would relate to a bash problem.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- A bashed animal now falls on its side, and your own bash is announced in large letters.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1748.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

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
