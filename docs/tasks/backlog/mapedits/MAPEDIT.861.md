---
id: "MAPEDIT.861"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4bb52859cc0c38b9703035f54a1e3a32"
requested_at: "2026-11-16T21:02:52Z"
closed: "2026-11-18"
---

# MAPEDIT.861 — legendhome

## Request and captured context

```json
{
  "context": {
    "current_room": "109999",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "109999"
  },
  "created_at": "2026-11-16T21:02:52Z",
  "description": "legendhome",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "4bb52859cc0c38b9703035f54a1e3a32",
  "rooms": [
    {
      "authored": {
        "centre": [
          394,
          -4
        ],
        "frame": "space:northern-entrance-of-the-last-homely-home",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          393,
          -18,
          0
        ]
      },
      "key": "fp:1d5cbd524bc2",
      "map_id": "109999",
      "mmapper_cell": [
        393,
        -4,
        0
      ],
      "name": "Zagabah's Parlour"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:02:57.782Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-17): Fixed on mapedit/batch-854 (spec tools/place_by_hand/mapedit854_rivendell_legend_homes.json): Zagabah's Parlour 109999 a legend home like Rivendell's others (display instance, family legend, door at 105222 west), so it takes no cell in the Northern Entrance miniature or the house. Undo: drop its space entry. Not seen on pictures yet: previews are off (the user, 2026-11-17); check after the landing.
