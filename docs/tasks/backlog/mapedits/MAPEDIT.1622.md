---
id: "MAPEDIT.1622"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "12ac9f36c064ad2f13d2ecad6a06c2da"
requested_at: "2026-12-29T10:44:59Z"
reporter: "86c4c606"
verification: {"visual": "Compare the saved report-1622 camera with the complete baked room and inspect adjoining exits from both sides"}
topic_plan: "docs/tasks/backlog/features/FEAT.844.md"
fast_check: "dwarven_hall_smoke and overlay validation"
deep_check: "ceilings_smoke and ceiling_halls_smoke with two-way route and prop clearance after bake"
implementers: ["01a2ba4d-b192-75e2-bff2-b749acf4a276"]
landed: "78b27d09b4b2 2026-12-29"
landed_work: "b20e3ad93274"
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1622 — This is still the same cavern or cave kit!!!

## Request and captured context

```json
{
  "context": {
    "current_room": "63",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "63"
  },
  "created_at": "2026-12-29T10:44:59Z",
  "description": "This is still the same cavern or cave kit!!!",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 116366,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 161.1,
      "looking_down_degrees": -1.5,
      "position": [
        8,
        -7.65,
        82
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "12ac9f36c064ad2f13d2ecad6a06c2da",
  "rooms": [
    {
      "authored": {
        "centre": [
          26.5,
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
          26,
          -41,
          -2
        ]
      },
      "key": "mume:15268459",
      "map_id": "63",
      "mmapper_cell": [
        24,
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
    "received_at": "2026-12-29T10:45:05.409Z"
  }
}
```

## What the picture shows

From floor level a broad rough brown floor meets a low perimeter of repeated blunt brown posts, narrow protrusions and planar brown walls. The whole top of the image beyond that rim is black. Compare wall model and floor finish to the rough cavern and smooth floor in the words.

_Read at intake on 2026-12-29 from the player's picture of the view (Codex); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The wall above the smooth floor of Gabil Felak 63 has varied rough rock and niches continuing into darkness, with no row of repeated cave panels.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Check the natural cavern kit from FEAT.844 against the old cave pieces and the words about smooth flooring.

Pre-bake report of 29 December 2026. Compare the recorded camera and the whole room after the Blue Mountains bake. Keep open until verified.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1622.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-29

Checked by Hardening 2026-12-29 21:25: every commit of feat/dwarf-bm-reports-1229@b20e3ad932 is contained in integration/bake-1229-1300; waits for that bake's landing and a look.

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.

## Note 2026-12-30

Not solved by what landed; the user rejected the repair on 2026-12-30. Carried on in FEAT.912 (the cavern built with the cave code).
