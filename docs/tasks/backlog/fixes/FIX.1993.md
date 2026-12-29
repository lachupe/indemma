---
id: "FIX.1993"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House kit Vale scale"
requests: ["006a69e25d35575d2cc3412e9ada583c"]
verification: {"scenario": "Compare the same figure against trees and a building at several camera distances from 9546. Check perspective and level transitions before changing scale."}
topic_plan: "self"
fast_check: "Compare figure and scenery scaling and bounding dimensions across detail levels."
deep_check: "Match 9546 using the reported view, near and far, and return."
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Vale scale"]
stage: "in-progress"
branch: "fix/vale-scale-1227"
worktree: "mume3d-vale-scale-1227"
stage_note: "Investigate independently from the Homestead panels. No character or camera scale changes unless supported by evidence."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit Vale scale", "machine": "archalpha", "worktree": "mume3d-vale-scale-1227", "branch": "fix/vale-scale-1227", "started": "2026-12-27T10:41:59Z"}
track: "House kit track"
---

# FIX.1993 — Ingrove figures and scenery appear to scale differently at distance

## Goal and scope

Ingrove figures and scenery appear to scale differently at distance.

## Covers

### Small Plantation (9546)

> At this distance either char scales down faster or the house and the trees scale down too slow

006a69e25d35575d2cc3412e9ada583c · <keep>/finds/request-pictures/006a69e25d35575d2cc3412e9ada583c.webp

## Request and captured context

```json
{
  "context": {
    "current_room": "9546",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9546"
  },
  "created_at": "2026-12-27T00:26:46Z",
  "description": "At this distance either char scales down faster or the house and the trees scale down too slow",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 202680,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 85.5,
      "looking_down_degrees": 24.6,
      "position": [
        7507.48,
        37.81,
        612.68
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "006a69e25d35575d2cc3412e9ada583c",
  "rooms": [
    {
      "authored": {
        "centre": [
          499,
          -73
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          499,
          -73,
          2.0949387550354
        ]
      },
      "key": "mume:8123077",
      "map_id": "9546",
      "mmapper_cell": [
        499,
        -73,
        0
      ],
      "name": "Small Plantation"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-27T00:26:53.102Z"
  }
}
```

## Acceptance

- Compare the same figure against trees and a building at several camera distances from 9546. Check perspective and level transitions before changing scale.

## Validation

Replay the captured view and the return approach on the candidate build. Record the build and matched views.

## Handoff / resume

Filed from the 27 December reports. No runtime verification yet.
