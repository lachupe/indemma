---
id: "MAPEDIT.1663"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "285f798ff242b906e940630e24090671"
requested_at: "2026-12-28T17:17:34Z"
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

# MAPEDIT.1663 — WHO window is too small, whois section has to be bigger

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
  "created_at": "2026-12-28T17:17:34Z",
  "description": "WHO window is too small, whois section has to be bigger",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 138760,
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
  "request_id": "285f798ff242b906e940630e24090671",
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
    "received_at": "2026-12-28T17:17:40.796Z"
  }
}
```

## What the picture shows

**1. View:** The camera is at about (29, -8.1, 24) in the display frame, a low, close view with a slight downward tilt of 8.7°. It faces roughly north-west (heading 306.6°). The viewed room is Kizdin Crafts (map id 69), which is also the current room. The room sits to the north of the camera, so the view is roughly toward it.

**2. What is drawn:**
- **Centre and right:** a large wall of tan, rectangular stone blocks, with a recessed doorway or opening and vertical pilasters. The stone is warm grey-brown, lit by a dim light.
- **Left:** a dark archway with a rounded stone pillar, and a dark recess beyond it.
- **Floor:** dark grey-brown flagstones on the lower right, with a raised step or ledge along the bottom right edge.
- **Top:** gold diamond ornaments set in the upper stone.
- **Small arrow:** a downward arrow near the centre right, probably marking the "down" exit.
- **Overlay:** a minimap at top right with a "Blue Mountains" label, a compass at top centre-right, and a clock reading 05:12 Night.
- **Text overlay:** the room description and "Exits: west, down".
- **Field Intel panel (bottom centre):** a small window with tabs (Who, Where, Whois, Quests, Achievements, and more). The Who list shows Applefell, Yanan, Ayabaraz, Odinskald and Raye, with Tell and Whois buttons. Below the list is Applefell's whois text, cut off at the panel edge. A bug-report field reads "indow is too small, whois section has to be bigger", with a tooltip "Ask the game about Applefell" over it.

**3. What looks wrong against the request:** The request is about the Field Intel window's size, which is a client UI issue, not a map problem. In the picture, the Who list fills the top of the panel, and the whois text runs out at the bottom of the panel, with empty space beneath it. The whois section is the cramped part, which matches the request. The 3D room itself shows no obvious broken geometry.

**Also seen:** the tooltip overlaps the bug-report text field and hides part of it; the whois text wraps in a narrow column; the panel's scrollbar sits against the right edge of the list.

**4. Captured pieces:** Most likely none of the map rooms. The request points at the Field Intel panel's whois section. If a room is involved at all, it is Kizdin Crafts (map 69), which is the viewed room. Confidence that the map is the target: low (about 15%). Confidence that the target is the Field Intel window: high.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The Who and Where window is bigger, shows whois beside the list, and no longer keeps an old whois around.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1663.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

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
