---
id: "MAPEDIT.1623"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "03e9110b22dcaf4f6c6d7d7dbc0dd9ac"
requested_at: "2026-12-29T10:45:19Z"
reporter: "86c4c606"
verification: {"visual": "Compare the saved report-1623 camera with the complete baked room and inspect adjoining exits from both sides"}
topic_plan: "docs/tasks/backlog/features/FEAT.844.md"
fast_check: "dwarven_hall_smoke and overlay validation"
deep_check: "ceilings_smoke and ceiling_halls_smoke with two-way route and prop clearance after bake"
implementers: ["01a2ba4d-b192-75e2-bff2-b749acf4a276"]
landed: "9a09e0c1af7d 2026-12-29"
landed_work: "b20e3ad93274"
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1623 — what is it that I can see above there?

## Request and captured context

```json
{
  "context": {
    "current_room": "61",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "61"
  },
  "created_at": "2026-12-29T10:45:19Z",
  "description": "what is it that I can see above there?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 113684,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 229.2,
      "looking_down_degrees": -15.8,
      "position": [
        -56,
        -7.65,
        94
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "03e9110b22dcaf4f6c6d7d7dbc0dd9ac",
  "rooms": [
    {
      "authored": {
        "centre": [
          22.5,
          -40.5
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
          22,
          -41,
          -2
        ]
      },
      "key": "mume:3549726",
      "map_id": "61",
      "mmapper_cell": [
        22,
        -38,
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
    "received_at": "2026-12-29T10:45:25.441Z"
  }
}
```

## What the picture shows

A lit coffered ceiling and white pier tops are visible at different heights over the left side of the cavern. A separate dark grey slab with a curved edge floats high in the black area near the centre, with a triangular black face dropping nearly to the floor on its right.

_Read at intake on 2026-12-29 from the player's picture of the view (Codex); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Looking back from Gabil Felak 61, the carved mountain remains visible. No neighbouring roof, underside, isolated pier tops or hanging triangle cuts the view.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Check the meeting of the raised tower cavern and adjacent dressed ceilings.

Pre-bake report of 29 December 2026. Compare the recorded camera and the whole room after the Blue Mountains bake. Keep open until verified.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1623.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-29

Checked by Hardening 2026-12-29 21:25: every commit of feat/dwarf-bm-reports-1229@b20e3ad932 is contained in integration/bake-1229-1300; waits for that bake's landing and a look.

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.

## Note 2026-12-30

Not solved by what landed; the user rejected the repair on 2026-12-30. Carried on in FEAT.912 (the cavern built with the cave code).
