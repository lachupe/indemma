---
id: "MAPEDIT.1118"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "196012c0ae4bca066b9ba5c99b257aaf"
requested_at: "2026-11-20T00:20:00Z"
stage: "shots"
stage_note: "triage 2026-12-01: a landing or hand spec names it; verify pictures before the user"
---

# MAPEDIT.1118 — and north is not a village, its some ruined 1.5 roomer

## Request and captured context

```json
{
  "context": {
    "current_room": "12193",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12193"
  },
  "created_at": "2026-11-20T00:20:00Z",
  "description": "and north is not a village, its some ruined 1.5 roomer",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "196012c0ae4bca066b9ba5c99b257aaf",
  "rooms": [
    {
      "authored": {
        "centre": [
          274,
          -169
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
          274,
          -169,
          0.41673743724823
        ]
      },
      "key": "mume:2776709",
      "map_id": "12193",
      "mmapper_cell": [
        274,
        -169,
        0
      ],
      "name": "Brush"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T00:20:10.350Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Class

Linked 2026-11-21 (coordinator): icon wrong kind or size (special objects): the class is FEAT.287; fixed with it.
