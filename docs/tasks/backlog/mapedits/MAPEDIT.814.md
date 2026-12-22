---
id: "MAPEDIT.814"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6e18d4c30c98de4620dd9dd4a50ca467"
requested_at: "2026-11-15T00:55:16Z"
closed: "2026-11-28"
---

# MAPEDIT.814 — right now this instance has two entrance, both separate, even thouigh standing back to back. Make it

## Request and captured context

```json
{
  "context": {
    "current_room": "109563",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "109563"
  },
  "created_at": "2026-11-15T00:55:16Z",
  "description": "right now this instance has two entrance, both separate, even thouigh standing back to back. Make it one, place exactly in the middle",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6e18d4c30c98de4620dd9dd4a50ca467",
  "rooms": [
    {
      "authored": {
        "centre": [
          248,
          -161
        ],
        "frame": "space:inside-the-tree-trunk",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:inside-the-tree-trunk",
        "position": [
          248,
          -161,
          0
        ]
      },
      "key": "mume:14026702",
      "map_id": "109563",
      "mmapper_cell": [
        248,
        -161,
        0
      ],
      "name": "Inside the Tree Trunk"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T00:55:27.402Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch mapedit-1115, 2026-11-15): One entrance on the line between At a Huge Tree 12075 and At the Edge of a Clearing 12076 (247.5,-165); the way from 12076 is a plain way into the same trunk; the house icon (paved doorstep) is replaced by the door icon.
Batch: tools/place_by_hand/hand_20261115_tree_trunk.json (spec hand-20261115-tree-trunk); undo: put back the portal `mume:4823071 west` without `at` and icon house. Visual acceptance: pending.
Model request: `building:tree-trunk-giant-chamber` (installed, ready: placement only) in docs/model-requests.md (2026-11-15)

## Acceptance 2026-11-17: broken

The user's words (tools/accept.py, 2026-11-17-1543.json):

> The actual instance is now exactly in the middle, but the ground between the two rooms broke down. This probably needs to be escalated and fixed as a general issue.

Capture rooms: 109563
