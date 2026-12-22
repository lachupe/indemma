---
id: "MAPEDIT.1079"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e35f90104cae5c743f099218db43346e"
requested_at: "2026-11-19T01:13:58Z"
closed: "2026-11-20"
---

# MAPEDIT.1079 — 1west needs some special instance icon

## Request and captured context

```json
{
  "context": {
    "current_room": "111768",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111768"
  },
  "created_at": "2026-11-19T01:13:58Z",
  "description": "1west needs some special instance icon",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e35f90104cae5c743f099218db43346e",
  "rooms": [
    {
      "authored": {
        "centre": [
          581,
          -87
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
          581,
          -87,
          2.08814549446106
        ]
      },
      "key": "mume:16140467",
      "map_id": "111768",
      "mmapper_cell": [
        581,
        -87,
        0
      ],
      "name": "Stygian Depths of Mirkwood"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T01:14:03.449Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): The fell forest instance's main way, west from Stygian Depths 111768, is drawn as a dead grown arch (model Grown_Arch_Dead, meshy-openings, installed) as its special icon; the instance's icon is thicket. Spec hand_20261119_mirkwood_east.json. Undo: drop the fell-stygian-forest line. Visual acceptance: pending.
