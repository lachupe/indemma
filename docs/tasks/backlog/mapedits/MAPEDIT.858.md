---
id: "MAPEDIT.858"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "719d4491ae97f39d514a2e2f5bc049a9"
requested_at: "2026-11-16T21:01:43Z"
closed: "2026-11-18"
---

# MAPEDIT.858 — this got to be a legendhome as well, part of north or south one

## Request and captured context

```json
{
  "context": {
    "current_room": "97059",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "97059"
  },
  "created_at": "2026-11-16T21:01:43Z",
  "description": "this got to be a legendhome as well, part of north or south one",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "719d4491ae97f39d514a2e2f5bc049a9",
  "rooms": [
    {
      "authored": {
        "centre": [
          390,
          -27
        ],
        "frame": "space:rivendell-2",
        "size": [
          1,
          1
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          390,
          -27,
          -2
        ]
      },
      "key": "fp:d85c792ee3fe",
      "map_id": "97059",
      "mmapper_cell": [
        389,
        -24,
        0
      ],
      "name": "Entrance Hall"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:01:48.300Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-17): Fixed on mapedit/batch-854 (spec tools/place_by_hand/mapedit854_rivendell_legend_homes.json): the Entrance Hall 97059 joins its two homes as one legend home (space:dwarven-council: 97059, Dwarven Council 97061 north, Nain's Chamber 97060 south; door on the Trail 8044's east side); space:nain-s-chamber turned down; mapedit8_legend_homes.json changed to match. Its cell now holds the Large Field moved west (MAPEDIT.859). Undo: in the evidence. Not seen on pictures yet (previews off, the user, 2026-11-17).
