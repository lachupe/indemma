---
id: "MAPEDIT.1628"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a333e7c9d374e946357262b1bf147d65"
requested_at: "2026-12-29T10:48:25Z"
reporter: "86c4c606"
verification: {"visual": "Compare the saved report-1628 camera with the complete baked room and inspect adjoining exits from both sides"}
topic_plan: "docs/tasks/backlog/features/FEAT.844.md"
fast_check: "dwarven_hall_smoke and overlay validation"
deep_check: "ceilings_smoke and ceiling_halls_smoke with two-way route and prop clearance after bake"
implementers: ["01a2ba4d-b192-75e2-bff2-b749acf4a276"]
landed: "50bf3fdeeb51 2026-12-29"
landed_work: "b20e3ad93274"
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1628 — The actual entrance gate to the blue mountains could be bigger and fancier

## Request and captured context

```json
{
  "context": {
    "current_room": "77",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "77"
  },
  "created_at": "2026-12-29T10:48:25Z",
  "description": "The actual entrance gate to the blue mountains could be bigger and fancier",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 140112,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 104,
      "looking_down_degrees": -0.5,
      "position": [
        64,
        1.55,
        157
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "a333e7c9d374e946357262b1bf147d65",
  "rooms": [
    {
      "authored": {
        "centre": [
          30,
          -45
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          30,
          -45,
          0
        ]
      },
      "key": "mume:4207078",
      "map_id": "77",
      "mmapper_cell": [
        30,
        -45,
        0
      ],
      "name": "Entrance Hall"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T10:48:31.863Z"
  }
}
```

## What the picture shows

The east door is a narrow brown rectangle with a small carved head above it. A pale rectangular wall insert surrounds it. The paired torches and helmeted guards are almost as prominent as the gate. The hall and columns dwarf the opening.

_Read at intake on 2026-12-29 from the player's picture of the view (Codex); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- From 77 the eastern entrance reads as two huge iron doors within a deep monumental carved frame. Keep both guards and the route clear. Check the smooth concealed face from 85.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

The hall and column changes alone do not enlarge the door. Check the actual door geometry and the reverse view separately.

Pre-bake report of 29 December 2026. Compare the recorded camera and the whole room after the Blue Mountains bake. Keep open until verified.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1628.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-29

Checked by Hardening 2026-12-29 21:25: every commit of feat/dwarf-bm-reports-1229@b20e3ad932 is contained in integration/bake-1229-1300; waits for that bake's landing and a look.

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
