---
id: "MAPEDIT.222"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "eb0f71580ad5dc760fd7d42987afc166"
requested_at: "2026-10-31T14:03:04Z"
closed: "2026-11-15"
---

# MAPEDIT.222 — move this and nothern room 1n, so that the east west exits of this room match

## Request and captured context

```json
{
  "context": {
    "current_room": "111158",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111158"
  },
  "created_at": "2026-10-31T14:03:04Z",
  "description": "move this and nothern room 1n, so that the east west exits of this room match",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "eb0f71580ad5dc760fd7d42987afc166",
  "rooms": [
    {
      "authored": {
        "centre": [
          76.0,
          -70.0
        ],
        "frame": "space:inside-a-small-cave",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:inside-a-small-cave",
        "position": [
          76.0,
          -70.0,
          0.0
        ]
      },
      "key": "mume:11743441",
      "map_id": "111158",
      "mmapper_cell": [
        76,
        -70,
        0
      ],
      "name": "Connecting Tunnel"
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

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/hand_20261031_east_lhun.json. Connecting Tunnel 111158 and Old Weapon Storage 111159 one north in their cave; 111158 east meets Moist Cave 111155. Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the batch's move above is on origin/main 4bf449eb8 (data/overlays/layout_hand.json); no follow-up left in this record. Nothing left to implement; status needs-verification until the user's look.
