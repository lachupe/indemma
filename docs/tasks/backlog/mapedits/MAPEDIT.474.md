---
id: "MAPEDIT.474"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c10691eeb5f081814d87f956b9edfd28"
requested_at: "2026-11-07T17:13:02Z"
closed: "2026-11-15"
---

# MAPEDIT.474 — i changed my mind, remove this and eastern room from their corresponding instances and place them in

## Request and captured context

```json
{
  "context": {
    "current_room": "11214",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11214"
  },
  "created_at": "2026-11-07T17:13:02Z",
  "description": "i changed my mind, remove this and eastern room from their corresponding instances and place them in the world. At the same time reduce tharbards icon by two northern rooms and in other ticket may be by southern rooms, i will add another ticket",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c10691eeb5f081814d87f956b9edfd28",
  "rooms": [
    {
      "authored": {
        "centre": [
          213.0,
          -185.0
        ],
        "frame": "space:tharbad",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          213.0,
          -185.0,
          0.0
        ]
      },
      "key": "mume:1258012",
      "map_id": "11214",
      "mmapper_cell": [
        213,
        -185,
        0
      ],
      "name": "Approaching the North Gate of Tharbad"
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

Outcome 2026-11-14 (arch, branch mapedit/older-448-480): already holds on main c9dc3e975 and 2489668f9: Approaching the North Gate 11214 stands in the world at 247,-172 and the stone building 93651 beside it at 248,-172; the city's icon is 2 x 1 (247..248, -173), the two northern rooms out of it (MAPEDIT.501 later kept the south gate rooms in the city). No edit. Undo: drop the 11214 and 93651 lines and the portal size of tools/place_by_hand/tharbad.json. Visual acceptance: pending.
