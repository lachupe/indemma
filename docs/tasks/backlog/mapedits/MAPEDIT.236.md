---
id: "MAPEDIT.236"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e588e2ebab325b634771890c6502ee5a"
requested_at: "2026-10-31T14:49:10Z"
closed: "2026-11-15"
---

# MAPEDIT.236 — south seems passable. This whole path east and west says canyon, but looks like small dip between th

## Request and captured context

```json
{
  "context": {
    "current_room": "113034",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "113034"
  },
  "created_at": "2026-10-31T14:49:10Z",
  "description": "south seems passable. This whole path east and west says canyon, but looks like small dip between the hills. Canyon should be strong wording",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e588e2ebab325b634771890c6502ee5a",
  "rooms": [
    {
      "authored": {
        "centre": [
          93.0,
          -62.0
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
          93.0,
          -62.0,
          1.69454824924469
        ]
      },
      "key": "mume:4635970",
      "map_id": "113034",
      "mmapper_cell": [
        93,
        -62,
        0
      ],
      "name": "Canyon Floor"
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

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/hand_20261031_tower_hills.json. Side lines: Canyon Floor 113034/113035 north and south, 112730 south cliffs; HS.99/100: the floor set into the land by at least 4 (the canyon walls); show after the next bake. Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.

## Acceptance 2026-11-15: done

The user's words (tools/accept.py, acc0208b.json):

> Very nice canyon now
