---
id: "MAPEDIT.544"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5774e28ae7288f3d6a62b78a788cb17b"
requested_at: "2026-11-09T22:59:59Z"
closed: "2026-11-14"
---

# MAPEDIT.544 — this layer may be placed above the lower with the bridge standing above the lower rooms

## Request and captured context

```json
{
  "context": {
    "current_room": "13241",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13241"
  },
  "created_at": "2026-11-09T22:59:59Z",
  "description": "this layer may be placed above the lower with the bridge standing above the lower rooms",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "5774e28ae7288f3d6a62b78a788cb17b",
  "rooms": [
    {
      "authored": {
        "centre": [
          296.0,
          -192.0
        ],
        "frame": "space:ost-in-edhil",
        "size": [
          1.0,
          1.0
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:ost-in-edhil",
        "position": [
          296.0,
          -192.0,
          1.0
        ]
      },
      "key": "mume:11612006",
      "map_id": "13241",
      "mmapper_cell": [
        299,
        -191,
        0
      ],
      "name": "Vaulted Belfry"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch B2 2026-11-10, spec `tools/place_by_hand/hand_20261110_b2_ost_in_edhil.json`, branch mapedit/ost-in-edhil-b2; plan storage-notes/followup/B2-layout-plan.md with the coordinator's changes): no cell moves: the Vaulted Belfry 13241 already stands over the Foundation of the Bell Tower 13277 (296,-192, s1 over s0), 13240 over the Sheltered Barracks 13276, and the rampart 13239 ("a badly decayed bridge") over the Breach 13264, its fall straight down. What was missing was the drawing: the storey stood alone in the void because Ost-in-Edhil's streets are FIELD in MMapper. FIX.436 (Storeys.street(): a street is CITY/ROAD terrain or a room with a ROAD-flagged exit) draws the storey with the town under it; tests/upper_storey_town_smoke.gd holds 13241 over 13277.
Undo: revert FIX.436's commit.
Visual acceptance: pending (the user's look after the landing).
