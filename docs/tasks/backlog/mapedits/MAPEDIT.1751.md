---
id: "MAPEDIT.1751"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5f471ad1d2bc2c8c3db9cb9c7099415f"
requested_at: "2026-12-29T15:55:43Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "Renewing a spell such as armour or shield makes its sound again"}
topic_plan: "self"
fast_check: "spell_shots_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "095019f81163 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["spell_shots_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "095019f81163 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1751 — no armour refresh sound

## Request and captured context

```json
{
  "context": {
    "current_room": "2049",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "2049"
  },
  "created_at": "2026-12-29T15:55:43Z",
  "description": "no armour refresh sound",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 90462,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        1443,
        33.27,
        884.1
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "5f471ad1d2bc2c8c3db9cb9c7099415f",
  "rooms": [
    {
      "authored": {
        "centre": [
          116,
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
          116,
          -89,
          2.48980975151062
        ]
      },
      "key": "mume:13393544",
      "map_id": "2049",
      "mmapper_cell": [
        116,
        -89,
        0
      ],
      "name": "Far Downs"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T15:55:49.319Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands at about x 1443, y 33, z 884, looking north (heading 0) and tilted down about 46°, with a 40° field of view. It is roughly 33 units high. The viewed and current room is Far Downs (map id 2049), where the player Agronom stands.

**2. What is drawn:**
- **Ground:** Very dark, almost black, with a faint dark green-grey tint. Scattered dark rocks or bushes are spread across it, more toward the right and far side.
- **Player:** A small figure with a cyan ring under it, near the bottom centre of the view, in the lower-middle of the screen.
- **Walls, doors, stairs, water, buildings, cliffs:** None are clearly visible. Night lighting hides the room's surroundings, so the room's exits cannot be read from this view.
- **Labels:** The room name "Far Downs" and the exit letters N, E, S, W appear in the top-left HUD panel, not in the 3D scene.
- **Minimap (top right):** Shows a wider grey-tiled area with the player's position marked. Its labels ("Greenholm", "The Seven Stars Inn") are not among the captured rooms.

**3. What looks wrong against the request:** The request concerns sound, not geometry. Nothing in the 3D view relates to it. The relevant event is in the transcript: "Your magic armour is revitalised." after the typed command "cast 'armour'". This is the message that the report wants silenced or not played as a sound. The map is not the source of the problem.

**Also seen:** The 3D view is almost entirely dark, so the room geometry cannot be judged from it.

**4. Likely target:** The request points at the armour-refresh message handling, not at any captured room. The only captured room is Far Downs (2049), and I am fairly confident (about 60%) that it is the location where the player was when the message occurred. There is no map piece to change based on this picture.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Renewing a spell such as armour or shield makes its sound again.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1751.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`spell_shots_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: spell_shots_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: spell_shots_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
