---
id: "MAPEDIT.678"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "80641c490044c33ac4c7894322663795"
requested_at: "2026-11-13T21:10:32Z"
closed: "2026-11-14"
---

# MAPEDIT.678 — how is the long hedge along north both drawn and missing in this room??

## Request and captured context

```json
{
  "context": {
    "current_room": "118011",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118011"
  },
  "created_at": "2026-11-13T21:10:32Z",
  "description": "how is the long hedge along north both drawn and missing in this room??",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "80641c490044c33ac4c7894322663795",
  "rooms": [
    {
      "authored": {
        "centre": [
          222.0,
          -79.0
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
          222.0,
          -79.0,
          1.80112087726593
        ]
      },
      "key": "mume:3593334",
      "map_id": "118011",
      "mmapper_cell": [
        222,
        -79,
        0
      ],
      "name": "Fields along the Old East Road"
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

## Outcome

FIX.490 (branch fix/490-hedge-trail): a missing item whose words a drawn item already says is the same thing read twice and stays on Drawn only (tools/room_notes.py); map-wide such pairs fell from 5187 to 292 (124 of them DISAGREE, kept on purpose). The hedge drawn as a hedge, not a mound, is MAPEDIT.681 / the S7 hedgerow commit 42f549b62 (feat/226-hills-r7).
