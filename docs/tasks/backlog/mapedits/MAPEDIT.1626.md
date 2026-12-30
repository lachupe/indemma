---
id: "MAPEDIT.1626"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "01a2ba4d-b192-75e2-bff2-b749acf4a276"
request_id: "0b26791e6c581ba4216382aaa0d6e6db"
requested_at: "2026-12-29T10:46:49Z"
reporter: "86c4c606"
verification: {"visual": "Compare the saved report-1626 camera with the complete baked room and inspect adjoining exits from both sides"}
topic_plan: "docs/tasks/backlog/features/FEAT.844.md"
fast_check: "dwarven_hall_smoke and overlay validation"
deep_check: "ceilings_smoke and ceiling_halls_smoke with two-way route and prop clearance after bake"
implementers: ["01a2ba4d-b192-75e2-bff2-b749acf4a276"]
stage: "in-progress"
branch: "feat/dwarf-bm-reports-1229"
worktree: "mume3d-dwarf-sites-1228"
assignment: {"session": "01a2ba4d-b192-75e2-bff2-b749acf4a276", "name": "01a2ba4d-b192-75e2-bff2-b749acf4a276", "machine": "archalpha", "worktree": "mume3d-dwarf-sites-1228", "branch": "feat/dwarf-bm-reports-1229", "started": "2026-12-29T10:58:53Z"}
---

# MAPEDIT.1626 — Also the same

## Request and captured context

```json
{
  "context": {
    "current_room": "97313",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "97313"
  },
  "created_at": "2026-12-29T10:46:49Z",
  "description": "Also the same",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 117074,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 206,
      "looking_down_degrees": -7.3,
      "position": [
        -60,
        -4.58,
        142
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "0b26791e6c581ba4216382aaa0d6e6db",
  "rooms": [
    {
      "authored": {
        "centre": [
          22.25,
          -43.5
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          2.5,
          2
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          22,
          -44,
          -1.33333337306976
        ]
      },
      "key": "mume:11304743",
      "map_id": "97313",
      "mmapper_cell": [
        22,
        -41,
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
    "received_at": "2026-12-29T10:46:54.086Z"
  }
}
```

## What the picture shows

Second angle from the same slope. A stepped brick retaining wall descends from left to right with a broad black opening between the brick tops and the underside of the low ceiling. Pale pillars show through on the right. Check the same ramp from both ends.

_Read at intake on 2026-12-29 from the player's picture of the view (Codex); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- At Dum Khazdul 97313 looking southwest, remove the stair-stepped brick silhouette and the void between wall and soffit. Preserve the return route.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Same ramp as MAPEDIT.1625, different side. Inspect both before closing either.

Pre-bake report of 29 December 2026. Compare the recorded camera and the whole room after the Blue Mountains bake. Keep open until verified.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1626.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-29

Checked by Hardening 2026-12-29 21:25: every commit of feat/dwarf-bm-reports-1229@b20e3ad932 is contained in integration/bake-1229-1300; waits for that bake's landing and a look.

## Note 2026-12-30

Implementation given to House kit by the architect (board 9715141e3c11). First round is measurement and plan: storage/topics/dum-khazdul-ramp-1230/.
