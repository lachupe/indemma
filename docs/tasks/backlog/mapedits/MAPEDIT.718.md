---
id: "MAPEDIT.718"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e97781c6552fd42772cb8ba7a4a7a04f"
requested_at: "2026-11-14T15:13:05Z"
closed: "2026-11-15"
---

# MAPEDIT.718 — north wall is missing

## Request and captured context

```json
{
  "context": {
    "current_room": "102579",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "102579"
  },
  "created_at": "2026-11-14T15:13:05Z",
  "description": "north wall is missing",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e97781c6552fd42772cb8ba7a4a7a04f",
  "rooms": [
    {
      "authored": {
        "centre": [
          216.25,
          -6
        ],
        "frame": "space:fornost-erain",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          216,
          -6,
          0
        ]
      },
      "key": "mume:4486158",
      "map_id": "102579",
      "mmapper_cell": [
        216,
        -2,
        0
      ],
      "name": "Arcade of Shops"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T15:13:12.863Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-14 (batch mreq-1114, branch mapedit/batch-mreq-1114): the Arcade of Shops 102579 north side (no way out, no border at all; the south side is stone) is closed by the shops' stone front (spec tools/place_by_hand/hand_20261114_mreq_fornost_arcade.json, boundaries north stone). Decided by worker, 2026-11-14: stone, as the other closed sides of Fornost's lots (MAPEDIT.612). Undo: drop the spec's 102579 line. Visual acceptance: pending.
