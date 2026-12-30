---
id: "MAPEDIT.1624"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "01939d84d3bee3f35141131c897738f6"
requested_at: "2026-12-29T10:45:41Z"
reporter: "86c4c606"
verification: {"visual": "Compare the saved report-1624 camera with the complete baked room and inspect adjoining exits from both sides"}
topic_plan: "docs/tasks/backlog/features/FEAT.844.md"
fast_check: "dwarven_hall_smoke and overlay validation"
deep_check: "ceilings_smoke and ceiling_halls_smoke with two-way route and prop clearance after bake"
implementers: ["01a2ba4d-b192-75e2-bff2-b749acf4a276"]
landed: "9a09e0c1af7d 2026-12-29"
landed_work: "b20e3ad93274"
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1624 — the cavern kit sucks here, the walls just abruptly end

## Request and captured context

```json
{
  "context": {
    "current_room": "64",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "64"
  },
  "created_at": "2026-12-29T10:45:41Z",
  "description": "the cavern kit sucks here, the walls just abruptly end",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 106400,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 303.1,
      "looking_down_degrees": -16.5,
      "position": [
        -88,
        -7.65,
        62
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "01939d84d3bee3f35141131c897738f6",
  "rooms": [
    {
      "authored": {
        "centre": [
          20.5,
          -38.5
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
          20,
          -39,
          -2
        ]
      },
      "key": "mume:1066984",
      "map_id": "64",
      "mmapper_cell": [
        21,
        -37,
        0
      ],
      "name": "Gabil Felak"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T10:45:48.033Z"
  }
}
```

## What the picture shows

The upper edge of the rough brown wall ends in a long sharply cut stepped silhouette against flat black. Two small lights sit on the wall. There is no visible continuation from these low sections into rock overhead.

_Read at intake on 2026-12-29 from the player's picture of the view (Codex); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- At Gabil Felak 64 the rough wall rises into continuous rock above the lamps, with no cut-off rim or exposed wall ends. Preserve the tower exits.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Check the new cavern edge against the entrance of the silver tower.

Pre-bake report of 29 December 2026. Compare the recorded camera and the whole room after the Blue Mountains bake. Keep open until verified.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1624.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-29

Checked by Hardening 2026-12-29 21:25: every commit of feat/dwarf-bm-reports-1229@b20e3ad932 is contained in integration/bake-1229-1300; waits for that bake's landing and a look.

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.

## Note 2026-12-30

Not solved by what landed; the user rejected the repair on 2026-12-30. Carried on in FEAT.912 (the cavern built with the cave code).
