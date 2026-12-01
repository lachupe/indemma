---
id: "MAPEDIT.1156"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "27a352558f202cebbcddd84ebf993da6"
requested_at: "2026-11-22T13:15:19Z"
stage: "shots"
stage_note: "already on main per MAPEDIT.1148 placement; pictures to confirm"
---

# MAPEDIT.1156 — at least this piece may be placed next to norther room. If needed moved to its instance.

## Request and captured context

```json
{
  "context": {
    "current_room": "111518",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111518"
  },
  "created_at": "2026-11-22T13:15:19Z",
  "description": "at least this piece may be placed next to norther room. If needed moved to its instance.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "27a352558f202cebbcddd84ebf993da6",
  "rooms": [
    {
      "authored": {
        "centre": [
          611,
          -78
        ],
        "frame": "space:emyn-nu-fuin",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:emyn-nu-fuin",
        "position": [
          611,
          -78,
          0
        ]
      },
      "key": "mume:6742471",
      "map_id": "111518",
      "mmapper_cell": [
        611,
        -78,
        0
      ],
      "name": "Precarious Overhang"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-22T13:15:24.494Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Triage (2026-11-23)

Category: A. Emyn-nu-Fuin land and layout (route: the Emyn session, on top of MAPEDIT.1148)
Note: layout: may already be met by 1148, check on the new bake

## Outcome (2026-11-23)

Checked against MAPEDIT.1148: 111518 now stands at (592,-69), directly south of its northern room 111517 at (592,-68), in the Emyn heart on the land. No further edit. Awaits a look on the baked map.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): already placed by MAPEDIT.1148 (111518 directly south of its northern room); no new edit. Not staged.

Capture rooms: 111518 111517
