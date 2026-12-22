---
id: "MAPEDIT.202"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e12351f4b2853c24dc221eea07bcba59"
requested_at: "2026-10-31T12:30:25Z"
closed: "2026-11-15"
---

# MAPEDIT.202 — make this an instance, looks too big on the map

## Request and captured context

```json
{
  "context": {
    "current_room": "778",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "778"
  },
  "created_at": "2026-10-31T12:30:25Z",
  "description": "make this an instance, looks too big on the map",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e12351f4b2853c24dc221eea07bcba59",
  "rooms": [
    {
      "authored": {
        "centre": [
          50.0,
          -58.0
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
          50.0,
          -58.0,
          0.884850561618805
        ]
      },
      "key": "mume:5244861",
      "map_id": "778",
      "mmapper_cell": [
        50,
        -58,
        0
      ],
      "name": "Roadside Alehouse"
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

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/hand_20261031_west_lhun.json. space:roadside-alehouse: 778 and its Kitchen 779 an instance entered east from 157. Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
