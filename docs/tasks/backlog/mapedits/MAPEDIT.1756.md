---
id: "MAPEDIT.1756"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "580646b91197ce4d872e82c6e11f3b18"
requested_at: "2026-12-29T16:06:14Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "The transcript keeps the size you drag it to and no longer covers the room description panel"}
topic_plan: "self"
fast_check: "hud_resize_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "2bfee299dadc 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["hud_resize_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "2bfee299dadc 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1756 — transcript should not cover room info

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
  "created_at": "2026-12-29T16:06:14Z",
  "description": "transcript should not cover room info",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 169158,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        1328.3,
        14.68,
        824.76
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "580646b91197ce4d872e82c6e11f3b18",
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
    "received_at": "2026-12-29T16:07:32.998Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks north (heading 0, north up) and tilts about 46° down, at a height of roughly 15 units. It is centred on the viewed room, A Dark Grove (map id 1969), where the player stands ("Agronom", status "fighting").

**2. What is drawn:**
- **Ground:** dark grey-blue, mottled and foggy, with a night tint. The area is largely open ground with no visible walls or doors.
- **Centre:** a large mass of brown-green vines spreads across the ground, with a "Thick tangle of vines" label and a "Mass of vines" label on the right. Red ring markers sit under the vines, and a red line runs from the player toward them.
- **North and far side:** dark standing figures, labelled "Grizzled werewolf", including one at the top centre.
- **West and near side:** more werewolves and boars, labelled "Boar" and "Grizzled werewolf" with health bars such as "Wounded".
- **Effects:** red and blue combat arcs on the ground, and a floating "Dodge" label near the player.
- **Left overlay:** the transcript panel covers the west third of the view from about y 225 down to the bottom. It sits directly under the room header ("A Dark Grove #1969") and the N/E/S exit buttons, which are at the top left.

**3. What looks wrong against the request:** The request says the transcript should not cover room info. The transcript panel is positioned directly beneath the room name and exit buttons, so it crowds that block and partly covers the monster labels at the left edge of the view. It should be moved or resized so it stays clear of the header and exits. The room name and exits themselves are not hidden.

**Also seen:** The bug report box overlaps the lower middle of the view. The target and door fields and the "aggressive/normal" controls at bottom right are clear of the transcript.

**4. Likely target:** The request most likely points at the transcript panel's overlap with the room header and exit buttons for A Dark Grove (map id 1969). I am fairly confident (about 80%) about this. I cannot confirm which overlay element is meant from the rooms list alone, since only room 1969 was captured.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The transcript keeps the size you drag it to and no longer covers the room description panel.
- A long room description or a crowded fight stays fully visible above the transcript.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1756.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`hud_resize_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: hud_resize_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: hud_resize_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
