---
id: "MAPEDIT.634"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2e5055db1c0b7be8f0684b80668e2a78"
requested_at: "2026-11-13T20:03:09Z"
closed: "2026-11-14"
---

# MAPEDIT.634 — east is a farm with a building or so, not a tower. replae the icon

## Request and captured context

```json
{
  "context": {
    "current_room": "117418",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117418"
  },
  "created_at": "2026-11-13T20:03:09Z",
  "description": "east is a farm with a building or so, not a tower. replae the icon",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "2e5055db1c0b7be8f0684b80668e2a78",
  "rooms": [
    {
      "authored": {
        "centre": [
          216.0,
          -56.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          216.0,
          -56.0,
          0.970618188381195
        ]
      },
      "key": "mume:7489600",
      "map_id": "117418",
      "mmapper_cell": [
        216,
        -56,
        0
      ],
      "name": "In Front of a Farm"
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

## Outcome 2026-11-14 (batch 2 Road to Fornost, branch mapedit/batch2-fornost-road)

The farm east of In Front of a Farm 117418 is drawn with the installed farmstead model (building:farmstead-mannish, family village), standing in the east half of 117418 (216.25,-56; half a cell wide) behind its gate, instead of the gate icon. Undo: drop the space entry space:intersection-between-fields (but its add, MAPEDIT.633) from tools/place_by_hand/hand_20261114_fornost_road.json (spec hand-20261114-fornost-road) and apply it again. Visual acceptance: pending.
