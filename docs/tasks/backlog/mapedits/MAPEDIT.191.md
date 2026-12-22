---
id: "MAPEDIT.191"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e18d906a102485adfe97d2a9f9541412"
requested_at: "2026-10-31T12:05:13Z"
closed: "2026-11-15"
---

# MAPEDIT.191 — make this an instance instead

## Request and captured context

```json
{
  "context": {
    "current_room": "18097",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "18097"
  },
  "created_at": "2026-10-31T12:05:13Z",
  "description": "make this an instance instead",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e18d906a102485adfe97d2a9f9541412",
  "rooms": [
    {
      "authored": {
        "centre": [
          30.0,
          -52.0
        ],
        "frame": "space:escape-route",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:escape-route",
        "position": [
          30.0,
          -52.0,
          0.0
        ]
      },
      "key": "mume:12976852",
      "map_id": "18097",
      "mmapper_cell": [
        30,
        -52,
        0
      ],
      "name": "Dwarven Mine"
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

## Batch 2026-10-31

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/hand_20261031_blue_mountains.json. space:escape-route drawn as an instance, not a miniature. Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
