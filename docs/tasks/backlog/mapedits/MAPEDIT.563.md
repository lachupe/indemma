---
id: "MAPEDIT.563"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c33ba698d5e1af4dc7a25dc610d17d05"
requested_at: "2026-11-10T23:38:55Z"
closed: "2026-11-11"
---

# MAPEDIT.563 — starting from this room, the rest should be ins

## Request and captured context

```json
{
  "context": {
    "current_room": "13350",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13350"
  },
  "created_at": "2026-11-10T23:38:55Z",
  "description": "starting from this room, the rest should be ins",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c33ba698d5e1af4dc7a25dc610d17d05",
  "rooms": [
    {
      "authored": {
        "centre": [
          288.0,
          -193.0
        ],
        "frame": "space:ost-in-edhil",
        "size": [
          1.0,
          1.0
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:ost-in-edhil",
        "position": [
          288.0,
          -193.0,
          -1.0
        ]
      },
      "key": "mume:10420886",
      "map_id": "13350",
      "mmapper_cell": [
        287,
        -202,
        0
      ],
      "name": "Threshold to the House of Mirdain"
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

Outcome (2026-11-11): the same request as MAPEDIT.564, cut short in the client (request 1e0738bc42e4ac1457cdb62d824399e0); closed as its duplicate, nothing to do here.
