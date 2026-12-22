---
id: "MAPEDIT.182"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9e8f7d1b96d6b28cd00b771a20caf1ed"
requested_at: "2026-10-31T11:58:18Z"
closed: "2026-11-15"
---

# MAPEDIT.182 — Actually, this room has to be squeezed in in the room to the left

## Request and captured context

```json
{
  "context": {
    "current_room": "76",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "76"
  },
  "created_at": "2026-10-31T11:58:18Z",
  "description": "Actually, this room has to be squeezed in in the room to the left",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9e8f7d1b96d6b28cd00b771a20caf1ed",
  "rooms": [
    {
      "authored": {
        "centre": [
          28.0,
          -44.0
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          28.0,
          -44.0,
          0.0
        ]
      },
      "key": "mume:15777097",
      "map_id": "76",
      "mmapper_cell": [
        28,
        -44,
        0
      ],
      "name": "Felak-Narbulum"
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

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/hand_20261031_blue_mountains.json. 75 and 76 share one cell (75 west half, 76 east half). Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the batch's move above is on origin/main 4bf449eb8 (data/overlays/layout_hand.json); no follow-up left in this record. Nothing left to implement; status needs-verification until the user's look.
