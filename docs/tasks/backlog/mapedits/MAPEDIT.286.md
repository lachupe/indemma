---
id: "MAPEDIT.286"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e5edf9301b0e2efedec64f47b0208fd6"
requested_at: "2026-10-31T23:31:09Z"
closed: "2026-11-15"
---

# MAPEDIT.286 — at least this room should be still in the world and on the map. Its a road

## Request and captured context

```json
{
  "context": {
    "current_room": "1880",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1880"
  },
  "created_at": "2026-10-31T23:31:09Z",
  "description": "at least this room should be still in the world and on the map. Its a road",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e5edf9301b0e2efedec64f47b0208fd6",
  "rooms": [
    {
      "authored": {
        "centre": [
          134.0,
          -87.0
        ],
        "frame": "space:michel-delving",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:michel-delving",
        "position": [
          134.0,
          -87.0,
          0.0
        ]
      },
      "key": "mume:16682965",
      "map_id": "1880",
      "mmapper_cell": [
        134,
        -87,
        0
      ],
      "name": "Michel Delving"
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

## Batch 2026-11-01

Michel Delving 1880 is a world room at (134,-87); the cave space space:michel-delving is rejected, only the tunnels 3306-3311 stay an instance (space:michel-delving-tunnels, down from 1880). Spec: tools/place_by_hand/hand_20261101_shire_east.json. Undo: drop its lines (and the hand-written entries named in the spec's notes in this batch) and bake again. Picture: storage/mapedit-batch/2026-11-01/C2/.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
