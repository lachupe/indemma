---
id: "MAPEDIT.1621"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d3f65aab57c2c3b9cae230ded2bbaf6d"
requested_at: "2026-12-29T10:43:24Z"
reporter: "86c4c606"
verification: {"visual": "Compare the saved report-1621 camera with the complete baked room and inspect adjoining exits from both sides"}
topic_plan: "docs/tasks/backlog/features/FEAT.844.md"
fast_check: "dwarven_hall_smoke and overlay validation"
deep_check: "ceilings_smoke and ceiling_halls_smoke with two-way route and prop clearance after bake"
implementers: ["01a2ba4d-b192-75e2-bff2-b749acf4a276"]
landed: "d6e05116576f 2026-12-29"
landed_work: "b20e3ad93274"
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1621 — why is this banner hanging in the air

## Request and captured context

```json
{
  "context": {
    "current_room": "1",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1"
  },
  "created_at": "2026-12-29T10:43:24Z",
  "description": "why is this banner hanging in the air",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 126052,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 52.7,
      "looking_down_degrees": 14.9,
      "position": [
        7.62,
        -3.94,
        44.87
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "d3f65aab57c2c3b9cae230ded2bbaf6d",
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
        "storey": -3
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          28,
          -37,
          -3
        ]
      },
      "key": "mume:9982930",
      "map_id": "1",
      "mmapper_cell": [
        26,
        -35,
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
    "received_at": "2026-12-29T10:43:31.056Z"
  }
}
```

## What the picture shows

High camera across the paved hall. A dark vertical banner stands alone on the floor just left of the player between the row of light stone columns and the north wall. A second dark banner against the torchlit wall has a visible crossbar. Check the first hanging against its intended support and the walking line.

_Read at intake on 2026-12-29 from the player's picture of the view (Codex); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Every banner in Kizdin Crafts 1 has a visible wall or post supporting the crossbar. Keep the centre clear from the reported High view and at eye height.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

The hand record requests two unpinned banners. Inspect support at both placements before reducing or anchoring them.

Pre-bake report of 29 December 2026. Compare the recorded camera and the whole room after the Blue Mountains bake. Keep open until verified.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1621.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-29

Checked by Hardening 2026-12-29 21:25: every commit of feat/dwarf-bm-reports-1229@b20e3ad932 is contained in integration/bake-1229-1300; waits for that bake's landing and a look.

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
