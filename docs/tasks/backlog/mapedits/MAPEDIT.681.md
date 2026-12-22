---
id: "MAPEDIT.681"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "22688f5513b6d7ebd0966b71483fc447"
requested_at: "2026-11-13T21:15:15Z"
closed: "2026-11-20"
---

# MAPEDIT.681 — there got to be briar and hedge. I guess north and west and may be even east

## Request and captured context

```json
{
  "context": {
    "current_room": "5001",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5001"
  },
  "created_at": "2026-11-13T21:15:15Z",
  "description": "there got to be briar and hedge. I guess north and west and may be even east",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "22688f5513b6d7ebd0966b71483fc447",
  "rooms": [
    {
      "authored": {
        "centre": [
          259.0,
          -78.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          259.0,
          -78.0,
          1.28948712348938
        ]
      },
      "key": "mume:14378989",
      "map_id": "5001",
      "mmapper_cell": [
        259,
        -78,
        0
      ],
      "name": "Top of the Trail"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): data/overlays/sides_hand.json line top-of-the-trail-hedge (hedge): Top of the Trail 5001 north and west ("the impenetrable briars of the hedge ... barring the way north"). East left open: the way down to the Ford over the Nen-i-Sul 5002 goes there. Undo: drop the line. Visual acceptance: pending.
