---
id: "MAPEDIT.1629"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c6aea88be448b57794f7380b896acdae"
requested_at: "2026-12-29T10:49:20Z"
reporter: "86c4c606"
verification: {"visual": "Compare the saved report-1629 camera with the complete baked room and inspect adjoining exits from both sides"}
topic_plan: "docs/tasks/backlog/features/FEAT.844.md"
fast_check: "dwarven_hall_smoke and overlay validation"
deep_check: "ceilings_smoke and ceiling_halls_smoke with two-way route and prop clearance after bake"
implementers: ["01a2ba4d-b192-75e2-bff2-b749acf4a276"]
landed: "352b62a29465 2026-12-29"
landed_work: "b20e3ad93274"
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1629 — this looks strange as well, opened up up there. Is this room also under the open sky? should this ro

## Request and captured context

```json
{
  "context": {
    "current_room": "85",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "85"
  },
  "created_at": "2026-12-29T10:49:20Z",
  "description": "this looks strange as well, opened up up there. Is this room also under the open sky? should this room actually be OUT in the east then??",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 129908,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 273.1,
      "looking_down_degrees": -30.5,
      "position": [
        80,
        1.55,
        160
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "c6aea88be448b57794f7380b896acdae",
  "rooms": [
    {
      "authored": {
        "centre": [
          31,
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
          31,
          -45,
          0
        ]
      },
      "key": "mume:1817127",
      "map_id": "85",
      "mmapper_cell": [
        31,
        -45,
        0
      ],
      "name": "An Inlaid Stone Walkway"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T10:49:27.165Z"
  }
}
```

## What the picture shows

Upward view through a bright blue sky gap. A whole neighbouring ceiling with square recesses and multiple pale upper piers appears suspended above the top edge of the gate wall. The opening exposes the back of the hall. Check the ceiling and the transition between 77, 85 and 86.

_Read at intake on 2026-12-29 from the player's picture of the view (Codex); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Looking west from 85 toward 77, hide the reverse ceiling surfaces and exposed pier tops. Preserve the smooth outer face and the road through 86 to 87. Verify the sky transition from both sides.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

The open sky was explicitly authored for 85. Room 86 describes climbing toward the surface, and the outdoor trail starts at 87. Check the gate shell before changing sky or layout.

Pre-bake report of 29 December 2026. Compare the recorded camera and the whole room after the Blue Mountains bake. Keep open until verified.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1629.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-29

Checked by Hardening 2026-12-29 21:25: every commit of feat/dwarf-bm-reports-1229@b20e3ad932 is contained in integration/bake-1229-1300; waits for that bake's landing and a look.

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
