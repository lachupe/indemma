---
id: "MAPEDIT.1675"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "aa7932fd4840077aed0c3941780cf4a3"
requested_at: "2026-12-28T17:30:41Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "In Slots & Quick you can edit what a slot runs, choose its icon and set its key"}
topic_plan: "self"
fast_check: "client_settings_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "0fa282de78f0 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["client_settings_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "0fa282de78f0 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1675 — cannot select an icon here?

## Request and captured context

```json
{
  "context": {
    "current_room": "71",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "71"
  },
  "created_at": "2026-12-28T17:30:41Z",
  "description": "cannot select an icon here?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 128848,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 355.8,
      "looking_down_degrees": 43.5,
      "position": [
        -19.61,
        48.5,
        89.81
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "aa7932fd4840077aed0c3941780cf4a3",
  "rooms": [
    {
      "authored": {
        "centre": [
          24.5,
          -36.5
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          2,
          2
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          24,
          -37,
          -2
        ]
      },
      "key": "mume:5774663",
      "map_id": "71",
      "mmapper_cell": [
        23,
        -36,
        0
      ],
      "name": "Bundushathur"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-28T17:30:47.937Z"
  }
}
```

## What the picture shows

**View:** The camera is at about (-19.6, 48.5, 89.8), looking north (heading 355.8°, near 0°) and tilted about 43.5° down, with a 40° field of view. It sits high and to the south of the viewed room, Bundushathur (map 71), and looks back toward it. The screenshot does not show a 3D view of the room. It is almost entirely a client UI.

**What is drawn:**
- **Centre:** A large Settings window, open on the "Slots & Quick" tab. Its left column lists Look, Feel, Input, Client, and Account sections, with "Client Settings" highlighted.
- **Action Bar Slots:** A grid of slot buttons (F1 to F12 and slots 13 to 24). Slot F4 "Say" is highlighted. Below it is a "Slot 4 · bound key: F4" editor with "Holds: Command…", "Runs: say test", and a Set button.
- **Quick Actions:** An empty section reading "None standing now."
- **Bug report popup:** A small box over the lower settings area, reading "bug report: cannot select an icon here?" with a close (×) button.
- **Background, left:** The game text panel. It shows the room description of Bundushathur, an exits line ("east, south"), and a scrolling log.
- **Bottom bar:** A row of action buttons (Kill, Say, Open, Close, Unlock, Lock, and empty F-key slots). The F3 slot shows a small coloured icon.
- **Top-right and right edge:** Status icons and a vertical column of small icon buttons.

**What looks wrong against the request:**
- The request is about selecting an icon, but no map room or icon is being selected. The "selected_space" field is empty, and the viewed room is 71.
- Guess: the icon the player means is either the F3 icon in the bottom bar or one of the right-edge icons. In the Slots & Quick grid, the empty slots show only "+" marks, so they may not accept an icon.
- The Settings window covers most of the game view, which may block clicks on those icons.

**Also seen:** The empty slots show only "+" signs and no icon. The Quick Actions area is empty.

**Which rooms:** The only captured room is **Bundushathur, map id 71** (current and viewed room). This is a weak match. The request concerns the client's icon selection, not the map, so I am not confident the map data is relevant. Confidence is low, roughly 30%.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- In Slots & Quick you can edit what a slot runs, choose its icon and set its key.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1675.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`client_settings_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: client_settings_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: client_settings_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
