---
id: "MAPEDIT.904"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "cfe365ada3d06f415ecf7bb98bc571b9"
requested_at: "2026-11-17T13:31:42Z"
closed: "2026-11-20"
---

# MAPEDIT.904 — it seems the enampment is 1s, but only sometimes? need to check. But place an icon 1s, of a village

## Request and captured context

```json
{
  "context": {
    "current_room": "14466",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "14466"
  },
  "created_at": "2026-11-17T13:31:42Z",
  "description": "it seems the enampment is 1s, but only sometimes? need to check. But place an icon 1s, of a village",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "cfe365ada3d06f415ecf7bb98bc571b9",
  "rooms": [
    {
      "authored": {
        "centre": [
          341,
          -179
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
          341,
          -179,
          4.3308424949646
        ]
      },
      "key": "mume:2088655",
      "map_id": "14466",
      "mmapper_cell": [
        341,
        -179,
        0
      ],
      "name": "South of a Tall Ridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T13:31:51.779Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Left 2026-11-19 (pack-1119): needs code/data: the way south from South of a Tall Ridge 14466 is UNMAPPED (a dynamic encampment, the user's "only sometimes"): there is no space or room to draw a village icon for.
