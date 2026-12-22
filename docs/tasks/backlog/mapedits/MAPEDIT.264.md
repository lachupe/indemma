---
id: "MAPEDIT.264"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8cb74ed0b773ab9c536a9eafed191fb0"
requested_at: "2026-10-31T23:17:20Z"
closed: "2026-11-15"
---

# MAPEDIT.264 — this room should be storey below the upper room

## Request and captured context

```json
{
  "context": {
    "current_room": "1584",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1584"
  },
  "created_at": "2026-10-31T23:17:20Z",
  "description": "this room should be storey below the upper room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "8cb74ed0b773ab9c536a9eafed191fb0",
  "rooms": [
    {
      "authored": {
        "centre": [
          97.0,
          -82.0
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
          97.0,
          -82.0,
          1.40455162525177
        ]
      },
      "key": "fp:cf897ab7fd9d",
      "map_id": "1584",
      "mmapper_cell": [
        97,
        -82,
        0
      ],
      "name": "Smoking Chamber"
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

## Batch 2026-11-01

Done by MAPEDIT.268: the camp is part of the Elven Village instance, where Smoking Chamber 1584 lies at (98,-82) storey -1, directly under Storage Tent 1590, by their up and down ways. The rule house space:storage-tent (a miniature) is rejected.

Undo: drop the spec's lines (spec `tools/place_by_hand/hand_20261101_shire_west.json`, applied to data/overlays/layout_hand.json) and apply again. Visual acceptance: pending the user's look (capture in storage/mapedit-batch/2026-11-01/C1/).

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the batch's move above is on origin/main 4bf449eb8 (data/overlays/layout_hand.json); no follow-up left in this record. Nothing left to implement; status needs-verification until the user's look.
