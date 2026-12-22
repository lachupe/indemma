---
id: "MAPEDIT.879"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "096649866af498f99aec5fc0fc97b2b0"
requested_at: "2026-11-16T21:11:38Z"
closed: "2026-11-18"
---

# MAPEDIT.879 — no need to be a miniature in an instance here

## Request and captured context

```json
{
  "context": {
    "current_room": "17236",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17236"
  },
  "created_at": "2026-11-16T21:11:38Z",
  "description": "no need to be a miniature in an instance here",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "096649866af498f99aec5fc0fc97b2b0",
  "rooms": [
    {
      "authored": {
        "centre": [
          186,
          -61
        ],
        "frame": "space:the-waterside-inn",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:village-square-of-dwaling",
        "position": [
          186,
          -61,
          0
        ]
      },
      "key": "mume:14384241",
      "map_id": "17236",
      "mmapper_cell": [
        186,
        -61,
        0
      ],
      "name": "The Waterside Inn"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:11:43.930Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-17, mapedit/batch-875): space:the-waterside-inn (a rule house space nested in the Dwaling instance) is rejected; the inn's rooms 17236 and 17237 stand in the Dwaling frame at their own cells under the inn's model (spec hand_20261116_dwaling.json). Undo: drop the line. Not seen on a picture: preview bakes were forbidden on 2026-11-17 (the user: "I will test later"); the user tests after the landing. Batch: mapedit/batch-875.
