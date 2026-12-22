---
id: "MAPEDIT.549"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "550a6bde033ae7261f393fad9ecbd3bc"
requested_at: "2026-11-09T23:06:38Z"
closed: "2026-11-14"
---

# MAPEDIT.549 — move this and following rooms (S and E) one west

## Request and captured context

```json
{
  "context": {
    "current_room": "13232",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13232"
  },
  "created_at": "2026-11-09T23:06:38Z",
  "description": "move this and following rooms (S and E) one west",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "550a6bde033ae7261f393fad9ecbd3bc",
  "rooms": [
    {
      "authored": {
        "centre": [
          341.0,
          -186.0
        ],
        "frame": "space:dunlending-hut",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:dunlending-hut",
        "position": [
          341.0,
          -186.0,
          0.0
        ]
      },
      "key": "mume:10360777",
      "map_id": "13232",
      "mmapper_cell": [
        341,
        -186,
        0
      ],
      "name": "Central Hearth"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-10 (batch hand-20261110-dunland-b3, branch mapedit/dunland-village-b3): the Central Hearth 13232 one cell west, against the Village Circle 13230 (the empty cell between them gone), with the Dunlending Hut 13393 south of it and the Chieftain's Quarters 13233 east of it moved one west too; the Storage Hut 13234 and the Private Corral 13235 squeezed into one cell (MAPEDIT.551) so 13233's way north still meets. All inside the village instance space:dunlending-hut; no world cell changes. Undo: drop the three lines from tools/place_by_hand/hand_20261110_dunland_b3.json and apply again. Visual acceptance: pending.
