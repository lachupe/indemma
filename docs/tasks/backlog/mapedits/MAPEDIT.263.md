---
id: "MAPEDIT.263"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "95ba6b85545c306381f70cd2abe2a9d7"
requested_at: "2026-10-31T23:15:52Z"
closed: "2026-11-15"
---

# MAPEDIT.263 — it seems this room should be 1 east. At least its north and south connection will work

## Request and captured context

```json
{
  "context": {
    "current_room": "103480",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "103480"
  },
  "created_at": "2026-10-31T23:15:52Z",
  "description": "it seems this room should be 1 east. At least its north and south connection will work",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "95ba6b85545c306381f70cd2abe2a9d7",
  "rooms": [
    {
      "authored": {
        "centre": [
          95.0,
          -92.0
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
          95.0,
          -92.0,
          1.68520724773407
        ]
      },
      "key": "mume:9439519",
      "map_id": "103480",
      "mmapper_cell": [
        95,
        -92,
        0
      ],
      "name": "Sandstone Hill"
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

Sandstone Hill 103480 moved one cell east to (96,-92), under Grassy Plain 10585684 (96,-91), so its north and south ways meet. Grasslands 176228 (103479) held that cell and moved one east to (97,-92). Trade-off: 103480's west way to Grasslands 103481 (94,-92) now skips one cell (jump 2).

Undo: drop the spec's lines (spec `tools/place_by_hand/hand_20261101_shire_west.json`, applied to data/overlays/layout_hand.json) and apply again. Visual acceptance: pending the user's look (capture in storage/mapedit-batch/2026-11-01/C1/).

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the batch's move above is on origin/main 4bf449eb8 (data/overlays/layout_hand.json); no follow-up left in this record. Nothing left to implement; status needs-verification until the user's look.
