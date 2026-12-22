---
id: "MAPEDIT.870"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6fdbbd53431f2b17dbabfc4e424c823e"
requested_at: "2026-11-16T21:03:29Z"
closed: "2026-11-18"
---

# MAPEDIT.870 — legendhome

## Request and captured context

```json
{
  "context": {
    "current_room": "105253",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "105253"
  },
  "created_at": "2026-11-16T21:03:29Z",
  "description": "legendhome",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6fdbbd53431f2b17dbabfc4e424c823e",
  "rooms": [
    {
      "authored": {
        "centre": [
          398,
          -5
        ],
        "frame": "space:northern-entrance-of-the-last-homely-home",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          397,
          -19,
          1
        ]
      },
      "key": "fp:2f742ea009ec",
      "map_id": "105253",
      "mmapper_cell": [
        399,
        -7,
        0
      ],
      "name": "Arcanum's Branch"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:03:34.779Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-17): Fixed on mapedit/batch-854 (spec tools/place_by_hand/mapedit854_rivendell_legend_homes.json): Arcanum's Branch 105253 a legend home like Rivendell's others (display instance, family legend, door at 105227's way up (a hatch)), so it takes no cell in the Northern Entrance miniature or the house. Undo: drop its space entry. Not seen on pictures yet: previews are off (the user, 2026-11-17); check after the landing.
