---
id: "MAPEDIT.644"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8313e2f3d0aa3acd3460ee8e872ff576"
requested_at: "2026-11-13T20:27:09Z"
closed: "2026-11-14"
---

# MAPEDIT.644 — this ledge looks totally unapproachable from the east and there is a cliff, but completelly OK to th

## Request and captured context

```json
{
  "context": {
    "current_room": "117922",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117922"
  },
  "created_at": "2026-11-13T20:27:09Z",
  "description": "this ledge looks totally unapproachable from the east and there is a cliff, but completelly OK to the west, but there is no exit west or exit down going west.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "8313e2f3d0aa3acd3460ee8e872ff576",
  "rooms": [
    {
      "authored": {
        "centre": [
          223.0,
          -63.0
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
          223.0,
          -63.0,
          2.05502724647522
        ]
      },
      "key": "mume:7840867",
      "map_id": "117922",
      "mmapper_cell": [
        223,
        -63,
        0
      ],
      "name": "On a Small Ledge"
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

The west side of On a Small Ledge 117922 is drawn closed by rock (side line mapedit644-small-ledge-west in data/overlays/sides_hand.json): the ledge runs along "a dense wall of rock" and has no way west; its one way stays the climb down east to Windswept Plains 117884. The class (open sides with no exit) is FIX.496. Undo: delete the line from sides_hand.json. Visual acceptance: pending.
