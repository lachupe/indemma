---
id: "MAPEDIT.694"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "61bf1615d60313e5281a44c6c812a52d"
requested_at: "2026-11-13T21:32:57Z"
closed: "2026-11-14"
---

# MAPEDIT.694 — add poll to the instance as well

## Request and captured context

```json
{
  "context": {
    "current_room": "5406",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5406"
  },
  "created_at": "2026-11-13T21:32:57Z",
  "description": "add poll to the instance as well",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "61bf1615d60313e5281a44c6c812a52d",
  "rooms": [
    {
      "authored": {
        "centre": [
          298.0,
          -83.0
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
          298.0,
          -83.0,
          0.70652174949646
        ]
      },
      "key": "mume:6818621",
      "map_id": "5406",
      "mmapper_cell": [
        298,
        -83,
        0
      ],
      "name": "A Hidden Pool"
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

## Outcome 2026-11-14 (batch 6 of 2026-11-14, branch mapedit/batch6-caves)

A Hidden Pool 5406 is in the cave's instance, one storey straight over A Hollowed-out Ridge 5405 (5405's way up;
"Dipping slightly below the pool"), spec tools/place_by_hand/hand_20261114_hollow_ridge.json. Its hidden way south to A Small Levee 5407 (in the world) is a way out with
no model on 5407's side.
Undo: take map:5406 out of `space:a-hollow-ridge`'s rooms and drop its line. Visual acceptance: pending.
