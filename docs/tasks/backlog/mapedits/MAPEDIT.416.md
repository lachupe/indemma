---
id: "MAPEDIT.416"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3b240db3669f6d82cbb8501806bf445e"
requested_at: "2026-11-07T01:21:50Z"
closed: "2026-11-15"
---

# MAPEDIT.416 — this is already part of the city, i guess. tharbad should be huge icon, like 6 rooms 2x3 from here t

## Request and captured context

```json
{
  "context": {
    "current_room": "11603",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11603"
  },
  "created_at": "2026-11-07T01:21:50Z",
  "description": "this is already part of the city, i guess. tharbad should be huge icon, like 6 rooms 2x3 from here to N N W",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "3b240db3669f6d82cbb8501806bf445e",
  "rooms": [
    {
      "authored": {
        "centre": [
          248,
          -174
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
          248,
          -174,
          0.715013563632965
        ]
      },
      "key": "mume:15428556",
      "map_id": "11603",
      "mmapper_cell": [
        248,
        -174,
        0
      ],
      "name": "The North-South Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:21:55.302Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch mapedit-1107-tharbad (branch mapedit/1107-tharbad, 2026-11-07): as 400. Undo: drop the line from its spec. Visual acceptance: needs-verification (the user's look).

Triage 2026-11-07: batch mapedit-1107-tharbad (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
