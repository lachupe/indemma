---
id: "MAPEDIT.224"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "288da66e36b0852cf8715fd379fc72ca"
requested_at: "2026-10-31T14:05:49Z"
closed: "2026-11-15"
---

# MAPEDIT.224 — there is no exit south, why is it completelly open? No height different, no hill, no cliff and yet i

## Request and captured context

```json
{
  "context": {
    "current_room": "943",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "943"
  },
  "created_at": "2026-10-31T14:05:49Z",
  "description": "there is no exit south, why is it completelly open? No height different, no hill, no cliff and yet its fully open",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "288da66e36b0852cf8715fd379fc72ca",
  "rooms": [
    {
      "authored": {
        "centre": [
          77.0,
          -68.0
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
          77.0,
          -68.0,
          1.51706862449646
        ]
      },
      "key": "mume:12839659",
      "map_id": "943",
      "mmapper_cell": [
        77,
        -68,
        0
      ],
      "name": "Worn Trail Descending Down to a Glen"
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

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/hand_20261031_east_lhun.json. Side line: 943 south rock_slope (the steep hills of its words; the Old Outpost hill stands there now); shows after the next bake. Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.

## Acceptance 2026-11-15: done

The user's words (tools/accept.py, acc0208b.json):

> exit south
