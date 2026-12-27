---
id: "FIX.1992"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "01a2b484-7cd8-7d62-942e-dcd483625d8a"
requests: ["7ce5530fcd23d95c6e6e378feaa2d511"]
verification: {"scenario": "Inspect 105225 on approach and return. Close the unintended hole while preserving the south entrance and the stair. Check FIX.1729 separately."}
topic_plan: "self"
fast_check: "tests.test_side_frames for the wall around an opening on a long room"
deep_check: "Match 105225 and 105227 captured views after bake, check stair and both directions across the entrance."
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "01a2b505-bbc2-7671-84d8-4a1443175d92", "Rivendell entrance walls"]
stage: "handed-over"
branch: "integration/rivendell-finish-1227@af5d8bb0da"
worktree: "mume3d-rivendell-finish-1227"
stage_note: "Included in nb3. Pending combined package checks and visual inspection. Staggered descents joined, 31 town and hill tests passed. See storage/topics/feat-633/rivendell-finish-1227/verification.md."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "machine": "archalpha", "worktree": "mume3d-rivendell-finish-1227", "branch": "integration/rivendell-finish-1227@af5d8bb0da", "started": "2026-12-27T08:19:27Z"}
---

# FIX.1992 — Rivendell northern entrance has an opening in the building shell

## Goal and scope

Rivendell northern entrance has an opening in the building shell.

## Covers

### Northern Entrance of the Last Homely Home (105225)

> There is a hole in the building

7ce5530fcd23d95c6e6e378feaa2d511 · <keep>/finds/request-pictures/7ce5530fcd23d95c6e6e378feaa2d511.webp

## Request and captured context

```json
{
  "context": {
    "current_room": "105225",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "105225"
  },
  "created_at": "2026-12-27T00:22:11Z",
  "description": "There is a hole in the building",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 239934,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 160.7,
      "looking_down_degrees": 36.7,
      "position": [
        5875.45,
        33.52,
        -265.6
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "7ce5530fcd23d95c6e6e378feaa2d511",
  "rooms": [
    {
      "authored": {
        "centre": [
          398.5,
          -4
        ],
        "frame": "space:northern-entrance-of-the-last-homely-home",
        "size": [
          2,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          394,
          -21,
          0
        ]
      },
      "key": "mume:14834",
      "map_id": "105225",
      "mmapper_cell": [
        398,
        -4,
        0
      ],
      "name": "Northern Entrance of the Last Homely Home"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-27T00:22:18.085Z"
  }
}
```

## Acceptance

- Look back through the same opening from 105227 and compare both the inner and outer faces.
- Inspect 105225 on approach and return. Close the unintended hole while preserving the south entrance and the stair. Check FIX.1729 separately.

MAPEDIT.1570 covers the main house entrance shown from the same room.

## Validation

Replay the captured view and the return approach on the candidate build. Record the build and matched views.

## Handoff / resume

Filed from the 27 December reports. No runtime verification yet.
