---
id: "MAPEDIT.1696"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "bed1bcdf4955dd55c5167097e6356a41"
requested_at: "2026-12-29T00:30:28Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "Settings rows line up on the right, and a shortcut hint sits beside its tick box"}
topic_plan: "self"
fast_check: "settings_window_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "85403a335419 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["settings_window_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "85403a335419 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1696 — The right side is not aligned, there is also some Ctrl+Shift+B ...

## Request and captured context

```json
{
  "context": {
    "current_room": "8058",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8058"
  },
  "created_at": "2026-12-29T00:30:28Z",
  "description": "The right side is not aligned, there is also some Ctrl+Shift+B ...",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 127200,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 96.6,
      "looking_down_degrees": -23.8,
      "position": [
        5821.49,
        1.55,
        -118.23
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "bed1bcdf4955dd55c5167097e6356a41",
  "rooms": [
    {
      "authored": {
        "centre": [
          390.5,
          -27.5
        ],
        "frame": "space:rivendell-2",
        "size": [
          2,
          2
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          390,
          -28,
          0
        ]
      },
      "key": "mume:9288971",
      "map_id": "8058",
      "mmapper_cell": [
        391,
        -14,
        0
      ],
      "name": "Observatory"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:30:40.326Z"
  }
}
```

## What the picture shows

**1. View:** The camera is at about (5821, 1.6, -118) in space rivendell-2, heading about 97° (roughly east), tilted about 24° down, with a 72° field of view. It is looking at Observatory (map id 8058), a top-floor room. The screenshot is mostly a Settings window, not the map. The 3D scene shows only at the edges.

**2. What is drawn:**
- **Settings window (centre, covering most of the view):** Left menu with Developer selected. Right pane shows "Developer options" (checked), a "Props in this room..." button, sky and weather preview dropdowns (Time of day, Moon, Weather "Clear", Fog "No fog", Ground), and Tools with "Mobs" (Ctrl+Shift+B, unchecked) and "Shift steps about in the room" (checked).
- **Bug report bar (lower centre of the window):** A text field reading "e is not aligned, there is also some Ctrl+Shift+B ..." The start of the message is cut off.
- **Behind the window:** Blue-grey sky or wall at upper left, dark wood-brown floor or ground at lower right, and a pale grey bar at the far right edge around y 130–200. Props or walls may sit around y 450–485 on the right edge (guess).
- **Chat log (bottom left):** Repeated "#createticket: mapedit request ... add a picture of your screen" lines and red "Not connected to MMapper" lines.
- **Room text (top left):** Observatory #8058, a glass-domed room with "Exits: down".

**3. What looks wrong against the request:**
- The request says the right side is not aligned. The visible right edge shows a pale grey bar and a possible tan item, which may be the misaligned piece (guess). The rest of the right side is hidden by the Settings window.
- The request mentions Ctrl+Shift+B. In the picture that is the Mobs tool shortcut, which is unchecked. The bug text is truncated, so the full complaint is unknown.
- Also seen: the bug report and mapper errors show the mapper was not connected, so room geometry may be stale. Floating or sunken pieces cannot be confirmed because the scene is mostly covered.

**4. Likely target:** Observatory (map id 8058), the viewed and current room. Confidence is moderate. The room is named in the context, but the "right side" pieces are only partly visible.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Settings rows line up on the right, and a shortcut hint sits beside its tick box.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1696.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`settings_window_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: settings_window_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: settings_window_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
