---
id: "MAPEDIT.1758"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a1650b663a8932e2d9d2d69bdc39b404"
requested_at: "2026-12-29T16:01:19Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "In a fight your hit points show MUME's word instead of an outdated figure once a hit has landed that MUME gave no new count for"}
topic_plan: "self"
fast_check: "fight_prompt_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "73dcd9b52cfe 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["fight_prompt_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "73dcd9b52cfe 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1758 — fight panel also shows full HP number even though the number is not known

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
  "created_at": "2026-12-29T16:01:19Z",
  "description": "fight panel also shows full HP number even though the number is not known",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 158064,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        1327.43,
        15.99,
        826.03
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "a1650b663a8932e2d9d2d69bdc39b404",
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
    "received_at": "2026-12-29T16:07:33.117Z"
  }
}
```

## What the picture shows

**View:** The camera sits above the grove at about height 16, looking north (heading 0) and tilted down about 46°, with a 40° field of view. The viewed room is A Dark Grove (map id 1969), and the player is in it.

**What is drawn:** The scene is a dark, mottled ground with trees and tall vines in the middle distance. A dense "Mass of vines" and "Thick tangle of vines" cover the centre, with red target rings on the ground. A Grizzled werewolf stands north-west of centre, another sits near the centre-left, and a Boar is to the right. The player's figure is at the bottom centre inside a cyan ring. A "Tree" tooltip hangs right of centre. The top-left panel shows the player, Agronom, at 393/394 HP. The bottom fight bar reads "Flee | 393/394 | Grizzled werewo... | Fine | Look". A bug report box covers the lower centre. The minimap is top right.

**What looks wrong against the request:** The request says the fight panel shows a full HP number for a target whose number is unknown. In the bottom bar, "393/394" sits directly beside "Grizzled werewo...", and the target's segmented bar carries only the word "Fine". So the number next to the monster name is the likely fault. It matches the player's own HP and should be replaced by the "Fine" condition text alone, with no numeric value, for the target. The request does not say what it should be instead.

**Also seen:** The bug report box overlaps the lower centre of the view. The "Tree" tooltip floats over the scene. The "Fine" segmented bar on the werewolf looks mostly full, which may or may not be accurate.

**Likely target:** The fight panel's target entry at the bottom of the screen, around the "393/394 Grizzled werewo..." text. I am fairly confident (about 75%) it is this UI element rather than any room geometry. The room A Dark Grove (1969) is only context.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- In a fight your hit points show MUME's word instead of an outdated figure once a hit has landed that MUME gave no new count for.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1758.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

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
