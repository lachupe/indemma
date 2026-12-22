---
id: "MAPEDIT.228"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "79b3b364c4ba6227497849f36c7bfd8c"
requested_at: "2026-10-31T14:30:40Z"
closed: "2026-11-15"
---

# MAPEDIT.228 — make this 3 indoor tower rooms an instance, house type

## Request and captured context

```json
{
  "context": {
    "current_room": "113722",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "113722"
  },
  "created_at": "2026-10-31T14:30:40Z",
  "description": "make this 3 indoor tower rooms an instance, house type",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "79b3b364c4ba6227497849f36c7bfd8c",
  "rooms": [
    {
      "authored": {
        "centre": [
          80.0,
          -66.0
        ],
        "frame": "space:way-station-of-tower-hills",
        "size": [
          1.0,
          1.0
        ],
        "storey": -1
      },
      "display": {
        "frame": "",
        "position": [
          83.0,
          -66.0,
          2.11277174949646
        ]
      },
      "key": "fp:4c260e5d32d5",
      "map_id": "113722",
      "mmapper_cell": [
        80,
        -66,
        -1
      ],
      "name": "Way Station of Tower Hills"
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

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/hand_20261031_tower_hills.json. space:way-station-of-tower-hills an instance, house type, entered from the Wagon Trail 113719. Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
