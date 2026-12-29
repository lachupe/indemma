---
id: "MAPEDIT.1753"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1d943e18269888c8f6650a5d6e835533"
requested_at: "2026-12-29T16:00:14Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "Your hit-point bar in the fight line is drawn in the same slots as your opponent's and is easier to read"}
topic_plan: "self"
fast_check: "fight_prompt_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "576a0a5222db 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["fight_prompt_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "576a0a5222db 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1753 — my HP is shown real BAD in the lower fight panel it should be the same slots setup as with werewolf

## Request and captured context

```json
{
  "context": {
    "current_room": "1969",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1969"
  },
  "created_at": "2026-12-29T16:00:14Z",
  "description": "my HP is shown real BAD in the lower fight panel it should be the same slots setup as with werewolf",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 154420,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        1328,
        15.99,
        826.03
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "1d943e18269888c8f6650a5d6e835533",
  "rooms": [
    {
      "authored": {
        "centre": [
          109,
          -86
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
          109,
          -86,
          1.24915087223053
        ]
      },
      "key": "mume:7764760",
      "map_id": "1969",
      "mmapper_cell": [
        109,
        -86,
        0
      ],
      "name": "A Dark Grove"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T16:00:21.548Z"
  }
}
```

## What the picture shows

**View:** The camera sits high above the grove, looking straight north (heading 0) and tilted down about 46°, with a 40° field of view. The viewed room is "A Dark Grove" (map id 1969). The captured position is far from the room's display coordinates, so the room may not be centred in the frame.

**What is drawn:**
- **Ground:** dark, near-black grey-green terrain with no walls, doors, stairs, water or buildings visible.
- **Props:** tangled olive-yellow vines and a dark shape at the centre, with a large mass of vines to the east (right) of centre.
- **Figures:** a wounded grizzled werewolf to the west (left) and a mass of vines in the centre-right.
- **Overlays:** red rings marking hostile targets, red lines from the player's position to them, and a cyan ring at the bottom centre under the player. Floating labels read "Grizzled werewolf", "Thick tangle of vines", and "Mass of vines / Healthy" with a segmented red health bar.
- **Lower fight panel:** Flee button, a green bar reading 393/394 (player HP), target name "Mass of vines", a red-tinted "Healthy" bar, then Look and Label buttons. Below is a row of action slots F1–F12 plus a Flee (keypad 0) slot.
- **Chat box:** a "bug report" input with the text "should be the same slots setup as with werewolf".

**What looks wrong against the request:**
- The target's health bar in the lower panel is drawn red and reads "Healthy", so it looks like bad HP even though the target is healthy. The player's own HP bar (393/394) is green and fine.
- The request asks for the same slot setup as with werewolf. The picture shows no werewolf-specific slot layout to compare against, so I can't confirm the difference from the image alone.

**Also seen:** the minimap and top-left panel are unremarkable; no clear gaps, floating or sunken pieces are visible.

**Likely target:** the lower fight panel in the bottom centre, specifically the target health bar and slot row, for room 1969 "A Dark Grove". Confidence is moderate (about 70%) that the panel is the subject; the exact slot difference is a guess.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Your hit-point bar in the fight line is drawn in the same slots as your opponent's and is easier to read.
- The fight line stays inside its space on narrow screens.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1753.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`fight_prompt_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: fight_prompt_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: fight_prompt_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
