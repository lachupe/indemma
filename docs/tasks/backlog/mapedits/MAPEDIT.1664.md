---
id: "MAPEDIT.1664"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3c914ac597640a604a53811a4efb4a40"
requested_at: "2026-12-28T17:18:38Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "The Who and Where window is bigger, shows whois beside the list, and no longer keeps an old whois around"}
topic_plan: "self"
fast_check: "info_window_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "567fd7516428 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["info_window_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "567fd7516428 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1664 — Clicked on where section right after using whois in "who" section. Whois stayed in the lower part of

## Request and captured context

```json
{
  "context": {
    "current_room": "69",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "69"
  },
  "created_at": "2026-12-28T17:18:38Z",
  "description": "Clicked on where section right after using whois in \"who\" section. Whois stayed in the lower part of th escreen.",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 129624,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 306.6,
      "looking_down_degrees": 8.7,
      "position": [
        29,
        -8.06,
        24
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "3c914ac597640a604a53811a4efb4a40",
  "rooms": [
    {
      "authored": {
        "centre": [
          28,
          -36.5
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1,
          2
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          28,
          -37,
          -2
        ]
      },
      "key": "mume:5880434",
      "map_id": "69",
      "mmapper_cell": [
        25,
        -36,
        0
      ],
      "name": "Kizdin Crafts"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-28T17:18:46.438Z"
  }
}
```

## What the picture shows

**1. View:** The camera is at about (29, -8.1, 24) in the display frame, looking along heading 306.6° (northwest, between north and west), tilted down 8.7°, with a 72° field of view. The viewed and current room is Kizdin Crafts (map id 69), a dwarven-halls entrance. The 3D view shows its interior near the room, not the Field Intel window.

**2. What is drawn:**
- **Ahead and center:** a large tan sandstone wall with a blocky masonry pattern, set in a corridor that runs into the distance.
- **Upper edge:** a ledge with small orange diamond ornaments along its top.
- **Left:** a dark archway with a stone pillar and a dark opening beyond it.
- **Center-right:** a vertical wooden or metal-banded door or pillar with orange ornaments.
- **Floor:** grey-tan flagstones, with a raised step or ledge at the lower right.
- **Small down-arrow marker** near (1488, 525), probably the "down" exit indicator.
- **Minimap, top right:** a cluster of grey room cells with the Blue Mountains label; a white dot marks the player.

**3. What looks wrong against the request:**
- **Field Intel panel:** the request says the Whois output stayed in the lower part of the screen after clicking the Where section. In the capture, the Where tab is active, and the Whois text ("Applefell the Man, Ring-maker / Man / wnswenswwnnwen") sits in the lower half of the panel, below the Where result ("Bimbadur, Kizdin Crafts (very near)"). This is the stale-content symptom the user describes.
- **Bug report box:** it overlaps the middle of the Field Intel panel at about y 840–880, covering the area between the Where result and the Whois text.
- **Also seen:** the room text reads "Exits: west, down", which matches the arrow. The chat log shows repeated hunger and thirst messages, unrelated to the bug.

**4. Likely target:** The request points at the Field Intel panel (the Where section), not at the 3D room. Kizdin Crafts (map id 69) is the room shown as "very near" there. I am fairly confident (about 80%) about the UI panel. The 3D room identification is less certain (about 60%), since the camera position has an ambiguous height and the frame coordinates are not fully clear.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The Who and Where window is bigger, shows whois beside the list, and no longer keeps an old whois around.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1664.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`info_window_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: info_window_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: info_window_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
