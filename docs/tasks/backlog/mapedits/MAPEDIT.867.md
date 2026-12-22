---
id: "MAPEDIT.867"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b79e5b0d548690e616fb9199cc43e87f"
requested_at: "2026-11-16T21:03:14Z"
closed: "2026-11-18"
---

# MAPEDIT.867 — legendhome

## Request and captured context

```json
{
  "context": {
    "current_room": "110004",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "110004"
  },
  "created_at": "2026-11-16T21:03:14Z",
  "description": "legendhome",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b79e5b0d548690e616fb9199cc43e87f",
  "rooms": [
    {
      "authored": {
        "centre": [
          399,
          -18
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
          399,
          -18,
          0
        ]
      },
      "key": "fp:094bf845c7e1",
      "map_id": "110004",
      "mmapper_cell": [
        399,
        -3,
        0
      ],
      "name": "Eur's Chamber"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:03:20.119Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-17): Fixed on mapedit/batch-854 (spec tools/place_by_hand/mapedit854_rivendell_legend_homes.json): Eur's Chamber 110004 a legend home like Rivendell's others (display instance, family legend, door at 105226 north), so it takes no cell in the Northern Entrance miniature or the house. Undo: drop its space entry. Not seen on pictures yet: previews are off (the user, 2026-11-17); check after the landing.
