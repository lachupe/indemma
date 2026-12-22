---
id: "MAPEDIT.550"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b921d2c55b63c88d17667ae31d93c59a"
requested_at: "2026-11-09T23:06:52Z"
closed: "2026-11-14"
---

# MAPEDIT.550 — this does not need to be a subinstance, all 3 rooms

## Request and captured context

```json
{
  "context": {
    "current_room": "13233",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13233"
  },
  "created_at": "2026-11-09T23:06:52Z",
  "description": "this does not need to be a subinstance, all 3 rooms",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b921d2c55b63c88d17667ae31d93c59a",
  "rooms": [
    {
      "authored": {
        "centre": [
          342.0,
          -186.0
        ],
        "frame": "space:chieftain-s-quarters",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:chieftain-s-quarters",
        "position": [
          342.0,
          -186.0,
          0.0
        ]
      },
      "key": "mume:6437595",
      "map_id": "13233",
      "mmapper_cell": [
        342,
        -186,
        0
      ],
      "name": "Chieftain's Quarters"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-10 (batch hand-20261110-dunland-b3, branch mapedit/dunland-village-b3): the rules' house space:chieftain-s-quarters (13233, 13234, 13235) rejected, so the three rooms are plain rooms of the village instance space:dunlending-hut; this replaced FEAT.202's hand entry that drew them as an instance of their own with the Dunland_Chiefs_Hall model (applied with --force). Undo: drop the space from tools/place_by_hand/hand_20261110_dunland_b3.json and put back FEAT.202's entry (display instance, model res://assets/props/meshy-next/Dunland_Chiefs_Hall.glb, model_height 5.0). Visual acceptance: pending.
