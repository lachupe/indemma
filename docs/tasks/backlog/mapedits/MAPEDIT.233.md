---
id: "MAPEDIT.233"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c64b264d45f61f0b38280465c954ebeb"
requested_at: "2026-10-31T14:40:51Z"
closed: "2026-11-15"
---

# MAPEDIT.233 — To the east of this room, terrain wise is a cliff and ravine. Currently it's replaced by a line of b

## Request and captured context

```json
{
  "context": {
    "current_room": "113156",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "113156"
  },
  "created_at": "2026-10-31T14:40:51Z",
  "description": "To the east of this room, terrain wise is a cliff and ravine. Currently it's replaced by a line of boulders. The same ravine as the room 1N states actually goes all the waz to the east and the rope bridge (exit east) is exactly for that",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c64b264d45f61f0b38280465c954ebeb",
  "rooms": [
    {
      "authored": {
        "centre": [
          88.0,
          -66.25
        ],
        "frame": "",
        "size": [
          1.0,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          88.0,
          -66.0,
          3.71263575553894
        ]
      },
      "key": "fp:737081d50e0d",
      "map_id": "113156",
      "mmapper_cell": [
        88,
        -66,
        0
      ],
      "name": "Meandering Ridgeline"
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

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/hand_20261031_tower_hills.json. Side line: the ravine under the rope bridge a chasm (mapedit233-ridge-ravine-bridge); shows after the next bake. Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
