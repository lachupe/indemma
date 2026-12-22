---
id: "MAPEDIT.866"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a9d09b442fc4397de0c6c31f2a48ae1f"
requested_at: "2026-11-16T21:03:17Z"
closed: "2026-11-18"
---

# MAPEDIT.866 — legendhome

## Request and captured context

```json
{
  "context": {
    "current_room": "110005",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "110005"
  },
  "created_at": "2026-11-16T21:03:17Z",
  "description": "legendhome",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a9d09b442fc4397de0c6c31f2a48ae1f",
  "rooms": [
    {
      "authored": {
        "centre": [
          400,
          -19
        ],
        "frame": "space:rivendell-2",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          400,
          -19,
          0
        ]
      },
      "key": "fp:cdd7cdd9c44d",
      "map_id": "110005",
      "mmapper_cell": [
        400,
        -4,
        0
      ],
      "name": "Cashel's Entwined Cottage"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:03:20.067Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-17): Fixed on mapedit/batch-854 (spec tools/place_by_hand/mapedit854_rivendell_legend_homes.json): Cashel's Entwined Cottage 110005 a legend home like Rivendell's others (display instance, family legend, door at 105226 east), so it takes no cell in the Northern Entrance miniature or the house. Undo: drop its space entry. Not seen on pictures yet: previews are off (the user, 2026-11-17); check after the landing.
