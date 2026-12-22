---
id: "MAPEDIT.656"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "12414253fe7ac832b71d2047c99437be"
requested_at: "2026-11-13T20:44:52Z"
closed: "2026-11-14"
---

# MAPEDIT.656 — there is no exit north, but there is an opening

## Request and captured context

```json
{
  "context": {
    "current_room": "3478",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3478"
  },
  "created_at": "2026-11-13T20:44:52Z",
  "description": "there is no exit north, but there is an opening",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "12414253fe7ac832b71d2047c99437be",
  "rooms": [
    {
      "authored": {
        "centre": [
          234.0,
          -67.0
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
          234.0,
          -67.0,
          1.5208899974823
        ]
      },
      "key": "mume:14703805",
      "map_id": "3478",
      "mmapper_cell": [
        234,
        -67,
        0
      ],
      "name": "A Small Trail Path"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-14, FIX.496): looked at with FIX.496's census, not proven in its class. 3478 north (3478:north|4921:south): a ruin wall with a ridge stretch measures closed on the bake's own pieces in the release land of 2026-11-14, before the fix and after it (no gap of 0.9 units where nothing 1.0 tall stands, counting a wall's stacked courses). The FIX.496 rule (taller fillers, ruin heaps over 1.0) also applies here. Look again after the next release bake: if it still reads open, say what is seen there (a missing wall piece in the client, a stretch that reads low), and it gets its own ticket.
