---
id: "MAPEDIT.479"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ab88b36453a84ef4002457d774c7c679"
requested_at: "2026-11-07T17:17:06Z"
closed: "2026-11-15"
---

# MAPEDIT.479 — probably to fix the previous problem with the roof drawin through the road - make this room an insta

## Request and captured context

```json
{
  "context": {
    "current_room": "11601",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11601"
  },
  "created_at": "2026-11-07T17:17:06Z",
  "description": "probably to fix the previous problem with the roof drawin through the road - make this room an instance instead, or just place it into the world?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ab88b36453a84ef4002457d774c7c679",
  "rooms": [
    {
      "authored": {
        "centre": [
          219.0,
          -201.0
        ],
        "frame": "space:warehouse",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          214.0,
          -193.0,
          -1.0
        ]
      },
      "key": "mume:13315265",
      "map_id": "11601",
      "mmapper_cell": [
        219,
        -201,
        0
      ],
      "name": "Warehouse"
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

Outcome 2026-11-14 (arch, branch mapedit/older-448-480): already holds on main c9dc3e975: the Warehouse 11601 (with 11605) is an instance (space:warehouse, display instance), the first of the user's two options. No edit. Undo: drop space:warehouse's display in tools/place_by_hand/tharbad.json. Visual acceptance: pending.
