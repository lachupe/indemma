---
id: "MAPEDIT.1138"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a97a06006e02d754be64b80c32868d88"
requested_at: "2026-11-20T01:13:15Z"
stage: "fixing"
branch: "mapedit/land-rest-1201"
stage_note: "acceptance 2026-12-01: broken, see the record"
---

# MAPEDIT.1138 — and west should be closed better. its a chasm

## Request and captured context

```json
{
  "context": {
    "current_room": "112026",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "112026"
  },
  "created_at": "2026-11-20T01:13:15Z",
  "description": "and west should be closed better. its a chasm",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a97a06006e02d754be64b80c32868d88",
  "rooms": [
    {
      "authored": {
        "centre": [
          599.75,
          -75
        ],
        "frame": "",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          600,
          -75,
          2.53736424446106
        ]
      },
      "key": "fp:56682a7f1c87",
      "map_id": "112026",
      "mmapper_cell": [
        599,
        -75,
        0
      ],
      "name": "Bottom of a Chasm"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T01:13:21.151Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Worker 2026-12-01 (branch mapedit/land-rest-1201): changed: hand side line `mapedit1137-1138-chasm-walls` (data/overlays/sides_hand.json): Bottom of a Chasm 112026's west side and 112027's east side drawn as cliffs, the chasm's walls (were rock with a 6.2 drop west, a mountain slope east). Undo: drop the line. Shows after the next bake.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Added new ticket. The paper thin wall solves trhe issue of blocking the exit, but looks silly

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
