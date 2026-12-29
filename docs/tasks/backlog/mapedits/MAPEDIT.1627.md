---
id: "MAPEDIT.1627"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "68fad32a43fcc2370a5e5741baee11d6"
requested_at: "2026-12-29T10:47:01Z"
reporter: "86c4c606"
verification: {"visual": "Compare the saved report-1627 camera with the complete baked room and inspect adjoining exits from both sides"}
topic_plan: "docs/tasks/backlog/features/FEAT.844.md"
fast_check: "dwarven_hall_smoke and overlay validation"
deep_check: "ceilings_smoke and ceiling_halls_smoke with two-way route and prop clearance after bake"
implementers: ["01a2ba4d-b192-75e2-bff2-b749acf4a276"]
landed: "db23fd83bd37 2026-12-29"
landed_work: "b20e3ad93274"
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1627 — very square opening

## Request and captured context

```json
{
  "context": {
    "current_room": "97327",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "97327"
  },
  "created_at": "2026-12-29T10:47:01Z",
  "description": "very square opening",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 121754,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 135.4,
      "looking_down_degrees": -9.6,
      "position": [
        -96,
        -7.65,
        126
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "68fad32a43fcc2370a5e5741baee11d6",
  "rooms": [
    {
      "authored": {
        "centre": [
          20,
          -42.5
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
          -43,
          -2
        ]
      },
      "key": "mume:13780027",
      "map_id": "97327",
      "mmapper_cell": [
        21,
        -40,
        0
      ],
      "name": "Dum Khazdul"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T10:47:10.940Z"
  }
}
```

## What the picture shows

The large hall has tall fluted piers. Between the middle pair a wide rectangular black hole with square top corners interrupts the brown wall, with a low stepped sill and no deep jambs or lintel framing the opening.

_Read at intake on 2026-12-29 from the player's picture of the view (Codex); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- At Dum Khazdul 97327 the south opening reads as part of the continuous vaulted hall with seated piers and apartment galleries. Keep both exits clear.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

The room extends west and south. Check the hall opening and gallery returns together before adding a frame.

Pre-bake report of 29 December 2026. Compare the recorded camera and the whole room after the Blue Mountains bake. Keep open until verified.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1627.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-29

Checked by Hardening 2026-12-29 21:25: every commit of feat/dwarf-bm-reports-1229@b20e3ad932 is contained in integration/bake-1229-1300; waits for that bake's landing and a look.

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
