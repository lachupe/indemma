---
id: "MAPEDIT.213"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f07f6288c9efa8556a1e7adcf8d710ee"
requested_at: "2026-10-31T13:38:14Z"
closed: "2026-11-15"
---

# MAPEDIT.213 — make it an instance

## Request and captured context

```json
{
  "context": {
    "current_room": "966",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "966"
  },
  "created_at": "2026-10-31T13:38:14Z",
  "description": "make it an instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "f07f6288c9efa8556a1e7adcf8d710ee",
  "rooms": [
    {
      "authored": {
        "centre": [
          70.0,
          -59.0
        ],
        "frame": "space:small-cave-3",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:small-cave-3",
        "position": [
          70.0,
          -59.0,
          0.0
        ]
      },
      "key": "mume:5099445",
      "map_id": "966",
      "mmapper_cell": [
        70,
        -59,
        0
      ],
      "name": "Small Cave"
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

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/hand_20261031_east_lhun.json. space:small-cave-3 drawn as an instance. Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
