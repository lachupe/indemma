---
id: "MAPEDIT.874"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "589e0112d80f8989103b36879f852705"
requested_at: "2026-11-16T21:05:36Z"
closed: "2026-11-18"
---

# MAPEDIT.874 — legendhome

## Request and captured context

```json
{
  "context": {
    "current_room": "8067",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8067"
  },
  "created_at": "2026-11-16T21:05:36Z",
  "description": "legendhome",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "589e0112d80f8989103b36879f852705",
  "rooms": [
    {
      "authored": {
        "centre": [
          398,
          -25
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
          398,
          -25,
          0
        ]
      },
      "key": "fp:fbb6114ffa8a",
      "map_id": "8067",
      "mmapper_cell": [
        402,
        -11,
        0
      ],
      "name": "Entrance"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:05:41.467Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-17): Fixed on mapedit/batch-854 (spec tools/place_by_hand/mapedit854_rivendell_legend_homes.json): Entrance 8067 with the rooms behind it (Hallway 8068, Library 8070, Bedchamber 8069, Magnolia's Resting Place 8065, Magnolia's Look-Out 8066; space:magnolia-s-house) a legend home like Rivendell's others (display instance, family legend, door at the Patio 8062's way up (a hatch)), so it takes no cell in the Northern Entrance miniature or the house. Undo: drop its space entry. Not seen on pictures yet: previews are off (the user, 2026-11-17); check after the landing.
